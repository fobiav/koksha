// Remote control: a participant who watches my stream asks for control; once
// allowed, their mouse and keyboard work in what I share. The core injects the
// input (Windows only so far); it never reaches Koksha windows, and when I move
// the mouse myself, their input goes silent for a second.
//
// Messages go over the call data channel (topic `ctl`, spec 07 §7.8), encrypted
// with the call key. Only one person controls at a time.

import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../language.dart';
import '../rust/bridge/api/input.dart' as bridge;
import '../windows/windows.dart';
import 'calls.dart';

/// Data channel topic for control.
const ctlTopic = 'ctl';

/// How long to wait for the answer to a control request.
const ctlAskTimeout = Duration(seconds: 30);

/// Mouse movement is sent no more often than this.
const ctlMoveInterval = Duration(milliseconds: 33);

/// Mouse buttons in messages: 0 left, 1 right, 2 middle.
enum CtlButton { left, right, middle }

/// Injecting someone's input on this computer (the core; a fake in tests).
abstract interface class RemoteInput {
  bool get supported;

  /// Start for the shared source; its size in pixels, `null` if it failed.
  (int, int)? begin(ScreenSource source);
  void end();
  void move(double x, double y);
  void button(CtlButton b, bool down);
  void wheel(int notches);
  void key(int hid, bool down);

  /// The owner pressed Esc twice (or Ctrl+Alt+Esc) since the last question.
  bool stopPressed();
}

class RustRemoteInput implements RemoteInput {
  const RustRemoteInput();

  @override
  bool get supported => bridge.inputSupported();

  @override
  (int, int)? begin(ScreenSource source) {
    final area = bridge.inputBegin(sourceId: source.id, window: source.window);
    return area == null ? null : (area.width, area.height);
  }

  @override
  void end() => bridge.inputEnd();

  @override
  void move(double x, double y) => bridge.inputMove(x: x, y: y);

  @override
  void button(CtlButton b, bool down) => bridge.inputButton(button: b.index, down: down);

  @override
  void wheel(int notches) => bridge.inputWheel(notches: notches);

  @override
  void key(int hid, bool down) => bridge.inputKey(hid: hid, down: down);

  @override
  bool stopPressed() => bridge.inputStopPressed();
}

final remoteInputProvider = Provider<RemoteInput>((ref) => const RustRemoteInput());

enum CtlNoticeKind {
  /// The sharer refused.
  denied,

  /// Control is unavailable on their computer.
  unsupported,

  /// No answer.
  timeout,

  /// Control ended (`identity`: whose or who).
  stopped,
}

class CtlNotice {
  const CtlNotice(this.seq, this.kind, this.identity);

  final int seq;
  final CtlNoticeKind kind;
  final String identity;
}

class RemoteControlState {
  const RemoteControlState({
    this.requests = const [],
    this.controlledBy,
    this.controlling,
    this.aspect = 16 / 9,
    this.pending,
    this.notice,
    this.mouse = true,
    this.keyboard = true,
  });

  /// Who asks to control my stream (`address|device`).
  final List<String> requests;

  /// Who controls my stream now.
  final String? controlledBy;

  /// Whose stream I control.
  final String? controlling;

  /// Aspect ratio of the source (width / height).
  final double aspect;

  /// Whom I asked and am waiting for.
  final String? pending;
  final CtlNotice? notice;

  /// What I allow the controller to use.
  final bool mouse;
  final bool keyboard;

  RemoteControlState copyWith({
    List<String>? requests,
    String? Function()? controlledBy,
    String? Function()? controlling,
    double? aspect,
    String? Function()? pending,
    CtlNotice? notice,
    bool? mouse,
    bool? keyboard,
  }) => RemoteControlState(
    requests: requests ?? this.requests,
    controlledBy: controlledBy != null ? controlledBy() : this.controlledBy,
    controlling: controlling != null ? controlling() : this.controlling,
    aspect: aspect ?? this.aspect,
    pending: pending != null ? pending() : this.pending,
    notice: notice ?? this.notice,
    mouse: mouse ?? this.mouse,
    keyboard: keyboard ?? this.keyboard,
  );
}

class RemoteControlController extends Notifier<RemoteControlState> {
  StreamSubscription<CallDataMessage>? _sub;
  Timer? _askTimer;
  Timer? _moveTimer;
  Timer? _stopKey;
  (double, double)? _nextMove;
  int _seq = 0;

  /// The injector is remembered while I am being controlled: buttons also have
  /// to be released while the controller is being destroyed, when providers
  /// cannot be read.
  RemoteInput? _input;

  ActiveCallController get _call => ref.read(activeCallProvider.notifier);

  @override
  RemoteControlState build() {
    _sub = _call.callData.where((m) => m.topic == ctlTopic).listen(_onMessage);
    ref.onDispose(() {
      _sub?.cancel();
      _askTimer?.cancel();
      _moveTimer?.cancel();
      _stopKey?.cancel();
      _input?.end();
    });
    ref.listen(activeCallProvider, (_, next) => _onCall(next));
    // Control was allowed over the old window, not over the new one.
    ref.listen(activeCallProvider.select((c) => c?.sharedId), (_, _) => _endControlled(notify: true));
    return const RemoteControlState();
  }

  String? get _me => ref.read(activeCallProvider)?.participants.where((p) => p.local).firstOrNull?.identity;

  void _onCall(ActiveCall? call) {
    if (call == null) {
      _endControlled(notify: false);
      _askTimer?.cancel();
      _moveTimer?.cancel();
      final notice = state.notice;
      state = RemoteControlState(notice: notice);
      return;
    }
    bool present(String id) => call.participants.any((p) => p.identity == id);
    bool sharing(String id) => call.participants.any((p) => p.identity == id && p.screenOn);
    // Sharing stopped: nothing left to control.
    final by = state.controlledBy;
    if (by != null && (!call.screenOn || !present(by))) _endControlled(notify: present(by));
    final target = state.controlling;
    if (target != null && !sharing(target)) {
      state = state.copyWith(controlling: () => null);
      _notify(CtlNoticeKind.stopped, target);
    }
    if (state.requests.any((r) => !present(r) || !call.screenOn)) {
      state = state.copyWith(requests: call.screenOn ? state.requests.where(present).toList() : const []);
    }
  }

  // --- I am sharing ---

  /// Let a participant control my stream (the previous controller is
  /// disconnected).
  Future<void> allow(String identity) async {
    final requests = state.requests.where((r) => r != identity).toList();
    final source = _call.sharedSource;
    final input = ref.read(remoteInputProvider);
    final area = source == null || !input.supported ? null : input.begin(source);
    if (area == null) {
      state = state.copyWith(requests: requests);
      await _send({'t': 'deny', 'to': identity, 'why': 'unsupported'});
      return;
    }
    final prev = state.controlledBy;
    if (prev != null && prev != identity) unawaited(_send({'t': 'stop', 'to': prev}));
    _input = input;
    // In one step: the panel on the screen stays the same window.
    state = state.copyWith(requests: requests, controlledBy: () => identity);
    _stopKey?.cancel();
    _stopKey = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (input.stopPressed()) _endControlled(notify: true);
    });
    await _send({'t': 'grant', 'to': identity, 'w': area.$1, 'h': area.$2});
  }

  Future<void> deny(String identity) async {
    state = state.copyWith(requests: state.requests.where((r) => r != identity).toList());
    await _send({'t': 'deny', 'to': identity});
  }

  /// Take control back.
  Future<void> revoke() async => _endControlled(notify: true);

  void _endControlled({required bool notify}) {
    final by = state.controlledBy;
    if (by == null) return;
    _stopKey?.cancel();
    _stopKey = null;
    _input?.end();
    _input = null;
    state = state.copyWith(controlledBy: () => null);
    if (notify) unawaited(_send({'t': 'stop', 'to': by}));
  }

  /// Mouse and keyboard separately; the choice is kept until the end of the
  /// call.
  void permit({bool? mouse, bool? keyboard}) {
    state = state.copyWith(mouse: mouse, keyboard: keyboard);
    // Pressed keys must not stay pressed.
    final source = _call.sharedSource;
    if (state.controlledBy != null && source != null) {
      _input?.end();
      _input?.begin(source);
    }
  }

  // --- I am controlling ---

  /// Ask the sharer for control.
  Future<void> ask(String identity) async {
    if (state.controlling != null || state.pending != null) return;
    state = state.copyWith(pending: () => identity);
    _askTimer?.cancel();
    _askTimer = Timer(ctlAskTimeout, () {
      if (state.pending != identity) return;
      state = state.copyWith(pending: () => null);
      _notify(CtlNoticeKind.timeout, identity);
    });
    await _send({'t': 'ask', 'to': identity});
  }

  /// Stop controlling (or cancel the request).
  Future<void> release() async {
    final target = state.controlling ?? state.pending;
    if (target == null) return;
    _askTimer?.cancel();
    _moveTimer?.cancel();
    _moveTimer = null;
    state = state.copyWith(controlling: () => null, pending: () => null);
    await _send({'t': 'stop', 'to': target});
  }

  /// Cursor: fractions 0…1 of the stream. Sent no more often than
  /// [ctlMoveInterval].
  void move(double x, double y) {
    if (state.controlling == null) return;
    _nextMove = (x.clamp(0, 1), y.clamp(0, 1));
    if (_moveTimer != null) return;
    _flushMove();
    _moveTimer = Timer.periodic(ctlMoveInterval, (_) {
      if (_nextMove == null) {
        _moveTimer?.cancel();
        _moveTimer = null;
      } else {
        _flushMove();
      }
    });
  }

  void _flushMove() {
    final m = _nextMove;
    if (m == null) return;
    _nextMove = null;
    unawaited(_send({'t': 'm', 'x': (m.$1 * 10000).round(), 'y': (m.$2 * 10000).round()}));
  }

  void button(CtlButton b, bool down) {
    if (state.controlling == null) return;
    _flushMove();
    unawaited(_send({'t': 'b', 'n': b.index, 'd': down}));
  }

  void wheel(int notches) {
    if (state.controlling == null || notches == 0) return;
    unawaited(_send({'t': 'w', 'n': notches}));
  }

  void key(int hid, bool down) {
    if (state.controlling == null) return;
    unawaited(_send({'t': 'k', 'c': hid, 'd': down}));
  }

  // --- common ---

  void _notify(CtlNoticeKind kind, String identity) =>
      state = state.copyWith(notice: CtlNotice(++_seq, kind, identity));

  Future<void> _send(Map<String, Object?> json) => _call.sendCallData(ctlTopic, json);

  void _onMessage(CallDataMessage m) {
    final j = m.json;
    final me = _me;
    final toMe = j['to'] == me;
    final from = m.identity;
    switch (j['t']) {
      case 'ask' when toMe:
        if (_call.sharedSource == null || !ref.read(remoteInputProvider).supported) {
          unawaited(_send({'t': 'deny', 'to': from, 'why': 'unsupported'}));
        } else if (!state.requests.contains(from) && state.controlledBy != from) {
          state = state.copyWith(requests: [...state.requests, from]);
        }
      case 'grant' when toMe && state.pending == from:
        _askTimer?.cancel();
        final w = j['w'], h = j['h'];
        final aspect = w is num && h is num && w > 0 && h > 0 ? w / h : 16 / 9;
        state = state.copyWith(pending: () => null, controlling: () => from, aspect: aspect);
      case 'deny' when toMe && state.pending == from:
        _askTimer?.cancel();
        state = state.copyWith(pending: () => null);
        _notify(j['why'] == 'unsupported' ? CtlNoticeKind.unsupported : CtlNoticeKind.denied, from);
      case 'stop' when toMe:
        if (state.controlling == from || state.pending == from) {
          _moveTimer?.cancel();
          _moveTimer = null;
          state = state.copyWith(controlling: () => null, pending: () => null);
          _notify(CtlNoticeKind.stopped, from);
        } else if (state.controlledBy == from) {
          _endControlled(notify: false);
        } else {
          // The request was withdrawn.
          state = state.copyWith(requests: state.requests.where((r) => r != from).toList());
        }
      case 'm' when state.controlledBy == from && state.mouse:
        final x = j['x'], y = j['y'];
        if (x is num && y is num) _input?.move(x / 10000, y / 10000);
      case 'b' when state.controlledBy == from && state.mouse:
        final n = j['n'];
        if (n is int && n >= 0 && n < CtlButton.values.length) _input?.button(CtlButton.values[n], j['d'] == true);
      case 'w' when state.controlledBy == from && state.mouse:
        final n = j['n'];
        if (n is int) _input?.wheel(max(-20, min(20, n)));
      case 'k' when state.controlledBy == from && state.keyboard:
        final c = j['c'];
        if (c is int) _input?.key(c, j['d'] == true);
    }
  }
}

final remoteControlProvider = NotifierProvider<RemoteControlController, RemoteControlState>(
  RemoteControlController.new,
);

/// While someone asks to control my screen or controls it, a panel at the top of
/// the screen shows who, with the answer or the way to stop it: the app itself is
/// usually behind what I am sharing. Lives as long as the app runs.
final controlPanelProvider = Provider<void>((ref) {
  const panel = PanelWindowTarget(PanelKind.control);
  ref.listen(remoteControlProvider.select((s) => s.controlledBy != null || s.requests.isNotEmpty), (_, needed) {
    final windows = ref.read(appWindowsProvider.notifier);
    needed ? windows.open(panel, ref.read(l10nProvider).callControlPanel) : windows.close(panel);
  });
});
