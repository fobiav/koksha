// Remote control: a participant who watches my stream asks for control; once
// allowed, their mouse and keyboard work in what I share. The core injects the
// input (Windows only so far); it never reaches Koksha windows, and when I move
// the mouse myself, their input goes silent for a second.
//
// Messages go over the call data channel (topic `ctl`, spec 07 §7.8), encrypted
// with the call key. Only one person controls at a time. Where direct
// connections are allowed, the input itself goes over a line of its own
// (`RemoteLine`), from core to core: the interface of neither computer makes it
// wait.
//
// The controller sees one cursor, the one of the other computer in the picture:
// it is where the presses go. An extension may show the own one instead, which is
// not late by the encoding and the network, or both (`ControlTuning`). Then the
// other one goes out of the picture: its place and shape are told to the viewers
// apart, and the controller's one takes the shape.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../language.dart';
import '../log.dart';
import '../rust/bridge/api/input.dart' as bridge;
import '../windows/windows.dart';
import 'calls.dart';

/// Data channel topic for control.
const ctlTopic = 'ctl';

/// How long to wait for the answer to a control request.
const ctlAskTimeout = Duration(seconds: 30);

/// Mouse movement is sent no more often than this.
const ctlMoveInterval = Duration(milliseconds: 10);

/// How often the sharer looks at their cursor.
const ctlCursorInterval = Duration(milliseconds: 33);

/// How often the input of a controller is described in the journal.
const ctlJournalStep = Duration(seconds: 10);

/// Messages about the cursor may be lost: a still one is repeated this often.
const ctlCursorRepeat = Duration(milliseconds: 500);

/// A cursor nobody tells about any more disappears.
const ctlCursorLifetime = Duration(seconds: 3);

/// A line that did not open or broke is tried again after this.
const ctlLineRetry = Duration(seconds: 10);

/// The controller is told about the same closed window no more often than this.
const ctlClosedRepeat = Duration(seconds: 1);

/// A note about a closed window disappears when nobody has pressed into it for so long.
const ctlClosedLifetime = Duration(seconds: 5);

/// Mouse buttons in messages: 0 left, 1 right, 2 middle.
enum CtlButton { left, right, middle }

/// The cursor of someone's shared screen, apart from the picture.
class RemoteCursor {
  const RemoteCursor(this.x, this.y, this.shape, {this.own = false});

  /// Fractions 0…1 of the stream.
  final double x;
  final double y;
  final CursorShape shape;

  /// The sharer moves the mouse, not the controller.
  final bool own;

  @override
  bool operator ==(Object other) =>
      other is RemoteCursor && other.x == x && other.y == y && other.shape == shape && other.own == own;

  @override
  int get hashCode => Object.hash(x, y, shape, own);
}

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

  /// What may be used from now on; whatever is pressed is released.
  void permit({required bool mouse, required bool keyboard});

  /// Windows of the system take the input: none, this one, or all of them until the input ends.
  void openSystem({bool all = false, ClosedWindow? one});

  /// The closed window of the system that has not taken the input since the last question.
  ClosedWindow? closed();

  /// Hides the cursor of the whole system until the input ends; while the owner moves the mouse, it
  /// is there.
  void hideCursor(bool on);

  /// The cursor over the source now; `null` if it cannot be told.
  RemoteCursor? cursor();

  /// What the input was like since the last question, for the journal; empty: nothing.
  String journal();

  /// How long the input waits and is being done, ms; `null` until some has come.
  double? delay();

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
  void permit({required bool mouse, required bool keyboard}) => bridge.inputPermit(mouse: mouse, keyboard: keyboard);

  @override
  void openSystem({bool all = false, ClosedWindow? one}) => bridge.inputOpenSystem(all: all, one: one);

  @override
  ClosedWindow? closed() => bridge.inputClosed();

  @override
  void hideCursor(bool on) => bridge.inputHideCursor(on_: on);

  @override
  RemoteCursor? cursor() {
    final c = bridge.inputCursor();
    return c == null ? null : RemoteCursor(c.x, c.y, c.shape, own: c.own);
  }

  @override
  String journal() => bridge.inputJournal();

  @override
  double? delay() => bridge.inputDelay();

  @override
  bool stopPressed() => bridge.inputStopPressed();
}

final remoteInputProvider = Provider<RemoteInput>((ref) => const RustRemoteInput());

/// A direct connection for the input alone (the core; a fake in tests).
abstract interface class RemoteLine {
  /// Begins a line to the one I control; the description for the other side.
  Future<String> offer(List<String> stun);

  /// Lets the one who controls me use it, until the input ends; the description
  /// for the answer.
  Future<String> answer(String offer, List<String> stun);
  void accept(String answer);
  bool get up;

  /// `false`: there is no line, the message has to go another way. A [movement]
  /// may be replaced by a newer one or lost.
  bool send(Map<String, Object?> message, {bool movement = false});

  /// One way, ms, and how many movements do not arrive, %.
  ({double ms, double lost})? get trip;
  void close();
}

class RustRemoteLine implements RemoteLine {
  const RustRemoteLine();

  @override
  Future<String> offer(List<String> stun) => bridge.controlLineOffer(stun: stun);

  @override
  Future<String> answer(String offer, List<String> stun) => bridge.controlLineAnswer(offer: offer, stun: stun);

  @override
  void accept(String answer) => bridge.controlLineAccept(answer: answer);

  @override
  bool get up => bridge.controlLineUp();

  @override
  bool send(Map<String, Object?> message, {bool movement = false}) =>
      bridge.controlLineSend(message: jsonEncode(message), movement: movement);

  @override
  ({double ms, double lost})? get trip => switch (bridge.controlLineTrip()) {
    final t? => (ms: t.ms, lost: t.lost),
    null => null,
  };

  @override
  void close() => bridge.controlLineClose();
}

final remoteLineProvider = Provider<RemoteLine>((ref) => const RustRemoteLine());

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

/// What the sharer has opened of the windows of the system.
enum SystemAccess { none, one, all }

/// A window of the other computer that does not take my input, and whether I have asked for it.
enum ClosedStage { closed, asked, refused }

typedef ClosedNote = ({SystemWindow what, ClosedStage stage});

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
    this.system = SystemAccess.none,
    this.opened,
    this.systemAsk,
    this.closed,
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

  /// What the controller may use of the windows of the system, and which one it is.
  final SystemAccess system;
  final SystemWindow? opened;

  /// What the controller asks to open.
  final ClosedWindow? systemAsk;

  /// What has just not taken my input on the computer I control.
  final ClosedNote? closed;

  RemoteControlState copyWith({
    List<String>? requests,
    String? Function()? controlledBy,
    String? Function()? controlling,
    double? aspect,
    String? Function()? pending,
    CtlNotice? notice,
    bool? mouse,
    bool? keyboard,
    SystemAccess? system,
    SystemWindow? Function()? opened,
    ClosedWindow? Function()? systemAsk,
    ClosedNote? Function()? closed,
  }) => RemoteControlState(
    requests: requests ?? this.requests,
    controlledBy: controlledBy != null ? controlledBy() : this.controlledBy,
    controlling: controlling != null ? controlling() : this.controlling,
    aspect: aspect ?? this.aspect,
    pending: pending != null ? pending() : this.pending,
    notice: notice ?? this.notice,
    mouse: mouse ?? this.mouse,
    keyboard: keyboard ?? this.keyboard,
    system: system ?? this.system,
    opened: opened != null ? opened() : this.opened,
    systemAsk: systemAsk != null ? systemAsk() : this.systemAsk,
    closed: closed != null ? closed() : this.closed,
  );
}

class RemoteControlController extends Notifier<RemoteControlState> {
  StreamSubscription<CallDataMessage>? _sub;
  Timer? _askTimer;
  Timer? _moveTimer;
  Timer? _stopKey;
  Timer? _cursorTimer;
  Timer? _journalTimer;
  Timer? _closedTimer;

  /// The last closed window the controller has pressed into, and when they were told about it.
  ClosedWindow? _refused;
  final _closedTold = Stopwatch();
  (double, double)? _nextMove;
  int _seq = 0;

  /// Number of the last sent mouse message and of the last obeyed one: fast
  /// messages may overtake each other.
  int _mouseSent = 0;
  int _mouseDone = -1;

  /// What those who asked for control want to be done here for them.
  final _wishes = <String, ({bool cursor, ScreenTuning screen})>{};

  /// What the one I control was last told about my wishes.
  Map<String, Object?>? _told;

  /// Whether the cursor goes apart from the picture now, and the number of the
  /// last message about it.
  bool _split = false;

  /// The input goes over the line now. It changes the way only while nothing is
  /// held: otherwise a release could come before its press.
  bool _onLine = false;

  /// Remembered, like [_input].
  late RemoteLine _line;
  final _held = <Object>{};
  Timer? _lineTimer;
  int _cursorSent = 0;

  /// The injector is remembered while I am being controlled: buttons also have
  /// to be released while the controller is being destroyed, when providers
  /// cannot be read.
  RemoteInput? _input;

  ActiveCallController get _call => ref.read(activeCallProvider.notifier);

  @override
  RemoteControlState build() {
    _line = ref.read(remoteLineProvider);
    _sub = _call.callData.where((m) => m.topic == ctlTopic).listen(_onMessage);
    ref.onDispose(() {
      _sub?.cancel();
      _askTimer?.cancel();
      _moveTimer?.cancel();
      _stopKey?.cancel();
      _cursorTimer?.cancel();
      _journalTimer?.cancel();
      _closedTimer?.cancel();
      _closeLine();
      _input?.end();
    });
    ref.listen(activeCallProvider, (_, next) => _onCall(next));
    // Control was allowed over the old window, not over the new one.
    ref.listen(activeCallProvider.select((c) => c?.sharedId), (_, _) => _endControlled(notify: true));
    ref.listen(controlTuningProvider, (before, now) {
      _tellWish();
      if (before?.hideHere != now.hideHere) unawaited(_applyCursor());
    });
    // However control ends, the line ends with it.
    listenSelf((before, now) {
      if (before?.controlling == now.controlling) return;
      _closedTimer?.cancel();
      if (now.closed != null) state = now.copyWith(closed: () => null);
      now.controlling == null ? _closeLine() : _openLine(now.controlling!);
    });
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
    _input = input..permit(mouse: state.mouse, keyboard: state.keyboard);
    _mouseDone = -1;
    // In one step: the panel on the screen stays the same window.
    _openSystem(SystemAccess.none);
    state = state.copyWith(requests: requests, controlledBy: () => identity);
    _stopKey?.cancel();
    _stopKey = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (input.stopPressed()) return _endControlled(notify: true);
      if (input.closed() case final window?) _tellClosed(identity, window);
    });
    _journalTimer?.cancel();
    _journalTimer = Timer.periodic(ctlJournalStep, (_) => _writeJournal());
    await _send({'t': 'grant', 'to': identity, 'w': area.$1, 'h': area.$2, if (_call.directWay != null) 'line': true});
    _applyScreen();
    await _applyCursor();
  }

  void _applyScreen() {
    final by = state.controlledBy;
    unawaited(
      _call
          .setScreenControlled(by == null ? null : _wishes[by]?.screen ?? const ScreenTuning())
          .catchError((Object e) => appLog.error('Control, the stream', e)),
    );
  }

  /// Whether the cursor is in the picture: one of the two has to be seen by the controller, so when
  /// it is hidden from the whole system, they are always told where it is.
  Future<void> _applyCursor() async {
    final by = state.controlledBy, input = _input;
    if (by == null || input == null) return _joinCursor();
    final hidden = ref.read(controlTuningProvider).hideHere;
    input.hideCursor(hidden);
    if (!hidden && !(_wishes[by]?.cursor ?? false)) return _joinCursor();
    if (!_split) await _splitCursor(input);
  }

  /// The cursor goes to the viewers apart from the picture.
  Future<void> _splitCursor(RemoteInput input) async {
    _split = true;
    try {
      await _call.setScreenCursor(false);
    } catch (e) {
      // It stays in the picture.
      appLog.error('Control, the cursor', e);
      _split = false;
      return;
    }
    // Control ended meanwhile.
    if (!_split) return;
    _cursorTimer?.cancel();
    RemoteCursor? told;
    final still = Stopwatch()..start();
    _cursorTimer = Timer.periodic(ctlCursorInterval, (_) {
      final now = input.cursor();
      if (now == null || now == told && still.elapsed < ctlCursorRepeat) return;
      told = now;
      still.reset();
      unawaited(
        _send({
          't': 'c',
          'i': ++_cursorSent,
          'x': (now.x * 10000).round(),
          'y': (now.y * 10000).round(),
          's': now.shape.name,
          'own': now.own,
        }, fast: true),
      );
    });
  }

  /// The cursor is a part of the picture again.
  void _joinCursor() {
    if (!_split) return;
    _split = false;
    _cursorTimer?.cancel();
    _cursorTimer = null;
    unawaited(_send({'t': 'c', 's': CursorShape.none.name}));
    unawaited(_call.setScreenCursor(true).catchError((Object e) => appLog.error('Control, the cursor', e)));
  }

  Future<void> _answerLine(String from, String offer) async {
    final way = _call.directWay, input = _input;
    if (way == null || input == null) return;
    try {
      final sdp = await _line.answer(offer, way.stun);
      // Control ended meanwhile: nothing may come over the line.
      if (!identical(_input, input) || state.controlledBy != from) return _input == null ? input.end() : null;
      await _send({'t': 'line', 'to': from, 'sdp': sdp});
    } catch (e) {
      appLog.error('Control, the line', e);
    }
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
    _journalTimer?.cancel();
    _writeJournal();
    _input?.end();
    _input = null;
    _joinCursor();
    _openSystem(SystemAccess.none);
    state = state.copyWith(controlledBy: () => null);
    _applyScreen();
    if (notify) unawaited(_send({'t': 'stop', 'to': by}));
  }

  void _writeJournal() {
    final now = _input?.journal() ?? '';
    if (now.isNotEmpty) appLog.add('Control', '$now; the cursor is ${_split ? 'apart from' : 'in'} the picture');
  }

  /// Mouse and keyboard separately; the choice is kept until the end of the
  /// call.
  void permit({bool? mouse, bool? keyboard}) {
    state = state.copyWith(mouse: mouse, keyboard: keyboard);
    _input?.permit(mouse: state.mouse, keyboard: state.keyboard);
  }

  /// Windows of the system for the controller until the end of control. What they have asked for is
  /// answered with it.
  void allowSystem(SystemAccess access) {
    final by = state.controlledBy, asked = state.systemAsk;
    if (by == null || access == SystemAccess.one && asked == null) return;
    _openSystem(access, one: asked);
    if (asked != null) {
      unawaited(_send({'t': 'opened', 'to': by, 'what': asked.kind.name, 'on': access != SystemAccess.none}));
    }
  }

  /// The answer "no" leaves what was opened before as it is.
  void denySystem() {
    final by = state.controlledBy, asked = state.systemAsk;
    if (by == null || asked == null) return;
    state = state.copyWith(systemAsk: () => null);
    unawaited(_send({'t': 'opened', 'to': by, 'what': asked.kind.name, 'on': false}));
  }

  void _openSystem(SystemAccess access, {ClosedWindow? one}) {
    final window = access == SystemAccess.one ? one : null;
    _input?.openSystem(all: access == SystemAccess.all, one: window);
    _refused = null;
    _closedTold.stop();
    state = state.copyWith(system: access, opened: () => window?.kind, systemAsk: () => null);
  }

  void _tellClosed(String by, ClosedWindow window) {
    final same = _refused?.kind == window.kind;
    _refused = window;
    if (same && _closedTold.isRunning && _closedTold.elapsed < ctlClosedRepeat) return;
    _closedTold
      ..reset()
      ..start();
    unawaited(_send({'t': 'closed', 'to': by, 'what': window.kind.name}));
  }

  // --- I am controlling ---

  /// Asks the sharer to open the window that has not taken my input.
  Future<void> askSystem() async {
    final to = state.controlling, note = state.closed;
    if (to == null || note == null || note.stage != ClosedStage.closed) return;
    _closedTimer?.cancel();
    state = state.copyWith(closed: () => (what: note.what, stage: ClosedStage.asked));
    await _send({'t': 'open', 'to': to, 'what': note.what.name});
  }

  void _showClosed(SystemWindow what, ClosedStage stage) {
    state = state.copyWith(closed: () => (what: what, stage: stage));
    _closedTimer?.cancel();
    _closedTimer = Timer(ctlClosedLifetime, () => state = state.copyWith(closed: () => null));
  }

  /// The other side said that it takes a line.
  final _lines = <String>{};

  /// The wishes go to the one I control when they are not what has been said before.
  void _tellWish() {
    final to = state.controlling;
    final wish = ref.read(controlTuningProvider).wish;
    if (to == null || mapEquals(wish, _told)) return;
    _told = wish;
    unawaited(_send({'t': 'set', 'to': to, ...wish}));
  }

  void _openLine(String target) {
    _lineTimer?.cancel();
    Future<void> tryNow() async {
      final way = _call.directWay;
      if (way == null || !_lines.contains(target) || _line.up) return;
      try {
        final sdp = await _line.offer(way.stun);
        if (state.controlling != target) return _line.close();
        await _send({'t': 'line', 'to': target, 'sdp': sdp});
      } catch (e) {
        appLog.error('Control, the line', e);
      }
    }

    _lineTimer = Timer.periodic(ctlLineRetry, (_) => unawaited(tryNow()));
    unawaited(tryNow());
  }

  void _closeLine() {
    _lineTimer?.cancel();
    if (_lineTimer != null) _line.close();
    _lineTimer = null;
    _onLine = false;
    _held.clear();
  }

  /// Input: over the line, if it is there.
  void _command(Map<String, Object?> message, {bool movement = false}) {
    if (!_onLine && _held.isEmpty && _lineTimer != null && _line.up) {
      _onLine = true;
      appLog.add('Control', 'the input goes past the interface');
    }
    if (_onLine) {
      if (_line.send(message, movement: movement)) return;
      _onLine = false;
      appLog.add('Control', 'the line is lost, the input goes with the messages of the call');
    }
    unawaited(_send(message, fast: movement, to: state.controlling));
  }

  void _hold(Object what, bool down) => down ? _held.add(what) : _held.remove(what);

  /// How the input goes to [identity], if over the line.
  ({double ms, double lost})? lineTrip(String identity) => _onLine && state.controlling == identity ? _line.trip : null;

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
    final cursor = ref.read(controlTuningProvider).wish['cursor']! as bool;
    _told = {'cursor': cursor};
    await _send({'t': 'ask', 'to': identity, if (cursor) 'cursor': true});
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
    // The line itself takes only as many as it can carry.
    if (_onLine) return;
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
    _at = m;
    _command({'t': 'm', ..._place()}, movement: true);
  }

  /// Where the cursor was last sent to.
  (double, double)? _at;

  /// A press carries its place too: the movement before it may get lost.
  Map<String, Object?> _place() => {
    'i': ++_mouseSent,
    if (_at case (final x, final y)) ...{'x': (x * 10000).round(), 'y': (y * 10000).round()},
  };

  void button(CtlButton b, bool down) {
    if (state.controlling == null) return;
    _flushMove();
    _command({'t': 'b', 'n': b.index, 'd': down, ..._place()});
    _hold(b, down);
  }

  void wheel(int notches) {
    if (state.controlling == null || notches == 0) return;
    _flushMove();
    _command({'t': 'w', 'n': notches, ..._place()});
  }

  void key(int hid, bool down) {
    if (state.controlling == null) return;
    _command({'t': 'k', 'c': hid, 'd': down});
    _hold(hid, down);
  }

  // --- common ---

  void _notify(CtlNoticeKind kind, String identity) =>
      state = state.copyWith(notice: CtlNotice(++_seq, kind, identity));

  Future<void> _send(Map<String, Object?> json, {bool fast = false, String? to}) =>
      _call.sendCallData(ctlTopic, json, fast: fast, to: to);

  /// Moves the cursor where the message says. A late movement is skipped, a
  /// press is always made in its own place.
  void _follow(Map<String, Object?> j, {bool press = false}) {
    if (j['i'] case final int i) {
      if (i <= _mouseDone && !press) return;
      _mouseDone = max(_mouseDone, i);
    }
    final x = j['x'], y = j['y'];
    if (x is num && y is num) _input?.move(x / 10000, y / 10000);
  }

  void _onMessage(CallDataMessage m) {
    final j = m.json;
    final me = _me;
    final toMe = j['to'] == me;
    final from = m.identity;
    switch (j['t']) {
      case 'ask' when toMe:
        _wishes[from] = (cursor: j['cursor'] == true, screen: const ScreenTuning());
        if (_call.sharedSource == null || !ref.read(remoteInputProvider).supported) {
          unawaited(_send({'t': 'deny', 'to': from, 'why': 'unsupported'}));
        } else if (!state.requests.contains(from) && state.controlledBy != from) {
          state = state.copyWith(requests: [...state.requests, from]);
        }
      case 'grant' when toMe && state.pending == from:
        _askTimer?.cancel();
        j['line'] == true ? _lines.add(from) : _lines.remove(from);
        final w = j['w'], h = j['h'];
        _at = _nextMove = null;
        final aspect = w is num && h is num && w > 0 && h > 0 ? w / h : 16 / 9;
        state = state.copyWith(pending: () => null, controlling: () => from, aspect: aspect);
        _tellWish();
      case 'set' when toMe && state.controlledBy == from:
        final before = _wishes[from];
        final now = (cursor: j['cursor'] == true, screen: ControlTuning.readScreen(j));
        _wishes[from] = now;
        if (now.screen != before?.screen) _applyScreen();
        if (now.cursor != before?.cursor) unawaited(_applyCursor());
      case 'closed' when toMe && state.controlling == from:
        final what = SystemWindow.values.asNameMap()[j['what']], now = state.closed;
        // An answer is waited for, or has just come.
        if (what == null || now?.stage == ClosedStage.asked) return;
        if (now?.stage == ClosedStage.refused && now?.what == what) return;
        _showClosed(what, ClosedStage.closed);
      case 'open' when toMe && state.controlledBy == from && state.systemAsk == null:
        // Exactly the window that was refused: meanwhile they may press into another one.
        final window = _refused;
        if (window == null || window.kind.name != j['what']) {
          unawaited(_send({'t': 'opened', 'to': from, 'what': j['what'], 'on': false}));
        } else {
          state = state.copyWith(systemAsk: () => window);
        }
      case 'opened' when toMe && state.controlling == from:
        final now = state.closed;
        if (now == null || now.what.name != j['what']) return;
        if (j['on'] == true) {
          _closedTimer?.cancel();
          state = state.copyWith(closed: () => null);
        } else {
          _showClosed(now.what, ClosedStage.refused);
        }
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
      case 'line' when toMe && j['sdp'] is String:
        final sdp = j['sdp']! as String;
        if (state.controlledBy == from) {
          unawaited(_answerLine(from, sdp));
        } else if (state.controlling == from) {
          _line.accept(sdp);
        }
      case 'm' when state.controlledBy == from:
        _follow(j);
      case 'b' when state.controlledBy == from:
        final n = j['n'];
        if (n is int && n >= 0 && n < CtlButton.values.length) {
          _follow(j, press: true);
          _input?.button(CtlButton.values[n], j['d'] == true);
        }
      case 'w' when state.controlledBy == from:
        final n = j['n'];
        if (n is int) {
          _follow(j);
          _input?.wheel(max(-20, min(20, n)));
        }
      case 'k' when state.controlledBy == from:
        final c = j['c'];
        if (c is int) _input?.key(c, j['d'] == true);
    }
  }
}

final remoteControlProvider = NotifierProvider<RemoteControlController, RemoteControlState>(
  RemoteControlController.new,
);

/// Cursors of the streams that are being controlled now, by the sharer.
class RemoteCursors extends Notifier<Map<String, RemoteCursor>> {
  final _last = <String, (int, Timer)>{};

  @override
  Map<String, RemoteCursor> build() {
    final sub = ref
        .read(activeCallProvider.notifier)
        .callData
        .where((m) => m.topic == ctlTopic && m.json['t'] == 'c')
        .listen(_onMessage);
    ref.onDispose(() {
      sub.cancel();
      for (final (_, timer) in _last.values) {
        timer.cancel();
      }
    });
    return const {};
  }

  void _onMessage(CallDataMessage m) {
    final CallDataMessage(:identity, json: j) = m;
    final x = j['x'], y = j['y'], i = j['i'];
    final shape = CursorShape.values.asNameMap()[j['s']] ?? CursorShape.arrow;
    final (before, timer) = _last[identity] ?? (0, null);
    if (x is! num || y is! num || i is! int) {
      // Control is over.
      return _forget(identity);
    }
    // A late one.
    if (i <= before) return;
    timer?.cancel();
    _last[identity] = (i, Timer(ctlCursorLifetime, () => _forget(identity)));
    state = {
      ...state,
      identity: RemoteCursor(
        (x / 10000).clamp(0, 1).toDouble(),
        (y / 10000).clamp(0, 1).toDouble(),
        shape,
        own: j['own'] == true,
      ),
    };
  }

  void _forget(String identity) {
    _last.remove(identity)?.$2.cancel();
    if (state.containsKey(identity)) state = {...state}..remove(identity);
  }
}

final remoteCursorsProvider = NotifierProvider<RemoteCursors, Map<String, RemoteCursor>>(RemoteCursors.new);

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
