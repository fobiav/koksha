// Hotkeys: the microphone, the stream, drawing, notifications. The keys are
// chosen in settings ([hotkeySettings]); some work while held or as a switch.
//
// In the app the keys come from the system events. Those that type nothing are
// also asked from the core, so they work above other programs: the voice and the
// stream during a call, drawing while I share my screen, the rest always.

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show DrawTool;
import '../desktop/desktop.dart';
import '../log.dart';
import '../messaging/presence.dart';
import '../settings/hotkey.dart';
import '../settings/setting.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'calls.dart';
import 'screen_overlay.dart';

/// Boards that the screen offers to draw on now; the last one offered is used
/// (a full-screen stream lies above the call panel).
class DrawTargets extends Notifier<Map<Object, String?>> {
  @override
  Map<Object, String?> build() => const {};

  void offer(Object owner, String? board) {
    if (state.containsKey(owner) && state[owner] == board) return;
    state = {...state, owner: board};
  }

  void remove(Object owner) {
    if (state.containsKey(owner)) state = {...state}..remove(owner);
  }
}

final drawTargetsProvider = NotifierProvider<DrawTargets, Map<Object, String?>>(DrawTargets.new);

/// A key is being chosen in settings: hotkeys are silent.
class HotkeyRecording extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) => state = on;
}

final hotkeyRecordingProvider = NotifierProvider<HotkeyRecording, bool>(HotkeyRecording.new);

/// A key asks to choose what to share: the window for it is shown by `AppShell`.
class ScreenPickRequest extends Notifier<int> {
  @override
  int build() => 0;

  void ask() => state++;
}

final screenPickRequestProvider = NotifierProvider<ScreenPickRequest, int>(ScreenPickRequest.new);

class AppHotkeys {
  AppHotkeys(this._ref) {
    HardwareKeyboard.instance.addHandler(_onKey);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _life = AppLifecycleListener(onInactive: _onInactive);
    _ref.listen(activeCallProvider.select((c) => (c != null, c?.screenOn ?? false)), (_, now) {
      if (!now.$1) _forget();
      _watch();
    });
    _ref.listen(settingsProvider, (_, _) => _watch(), fireImmediately: true);
  }

  final Ref _ref;
  late final AppLifecycleListener _life;

  /// How often the core is asked about the keys.
  static const _poll = Duration(milliseconds: 30);

  /// Pressed now → how to return everything (`null` for a switch).
  final _down = <HotkeySetting, (Hotkey, VoidCallback?)>{};

  /// What a switch returns to when pressed again.
  VoidCallback? _back;
  DrawTool? _switched;

  Timer? _timer;

  /// The keys the core is asked about.
  Map<HotkeySetting, Hotkey> _asked = const {};
  final _pointers = <int>{};
  final _waiting = <VoidCallback>[];

  DrawingController get _draw => _ref.read(drawingProvider.notifier);
  DrawingState get _state => _ref.read(drawingProvider);
  ScreenPen get _pen => _ref.read(screenPenProvider.notifier);

  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _life.dispose();
    _timer?.cancel();
  }

  /// The call is over: there is nothing to draw on.
  void _forget() {
    _down.removeWhere((s, _) => s.action.group == HotkeyGroup.drawing);
    _waiting.clear();
    _back = null;
    _switched = null;
  }

  Hotkey _valueOf(HotkeySetting s) => _ref.read(settingsProvider.notifier).valueOf(s);

  // ---------- Keys ----------

  static bool get _typing {
    final at = FocusManager.instance.primaryFocus?.context;
    return at != null && (at.widget is EditableText || at.findAncestorWidgetOfExactType<EditableText>() != null);
  }

  bool _onKey(KeyEvent e) {
    if (e is KeyDownEvent) {
      final pressed = Hotkey.of(e, HotkeyMode.toggle);
      for (final s in hotkeySettings.values) {
        final k = _valueOf(s);
        if (k.sameKeys(pressed) && _works(s) && (k.silent || !_typing)) _press(s, k);
      }
    } else if (e is KeyUpEvent) {
      _release((_, k) => k.key == e.physicalKey.usbHidUsage);
    }
    return false;
  }

  /// Another window took the keyboard: the key will be released there.
  void _onInactive() => _release((s, _) => !_asked.containsKey(s));

  /// Whether the action has a meaning now; [above]: from another program.
  bool _works(HotkeySetting s, {bool above = false}) {
    final call = _ref.read(activeCallProvider);
    return switch (s.action.group) {
      HotkeyGroup.voice => call != null || !above,
      HotkeyGroup.stream => call != null,
      HotkeyGroup.drawing => call != null && (!above || call.screenOn),
      HotkeyGroup.system => true,
    };
  }

  void _watch() {
    _asked = {
      if (_ref.read(screenOverlayProvider).supported)
        for (final s in hotkeySettings.values)
          if (_valueOf(s) case final k when k.assigned && k.silent && _works(s, above: true)) s: k,
    };
    if (_asked.isEmpty) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(_poll, (_) => _ask());
    }
  }

  static const _ctrl = [0x000700E0, 0x000700E4];
  static const _shift = [0x000700E1, 0x000700E5];
  static const _alt = [0x000700E2, 0x000700E6];

  void _ask() {
    final keys = {..._asked};
    final codes = [..._ctrl, ..._shift, ..._alt, for (final k in keys.values) k.key!];
    final down = _ref.read(screenOverlayProvider).keysDown(codes);
    bool any(List<int> of) => of.any((c) => down[codes.indexOf(c)]);
    final (ctrl, shift, alt) = (any(_ctrl), any(_shift), any(_alt));
    for (final MapEntry(key: s, value: k) in keys.entries) {
      final held = down[codes.indexOf(k.key!)];
      if (!held) {
        _release((_, x) => x.key == k.key);
        continue;
      }
      bool same(List<int> own, bool wanted, bool now) => own.contains(k.key) || wanted == now;
      if (same(_ctrl, k.ctrl, ctrl) && same(_shift, k.shift, shift) && same(_alt, k.alt, alt)) _press(s, k);
    }
  }

  void _press(HotkeySetting s, Hotkey k) {
    if (_down.containsKey(s) || _ref.read(hotkeyRecordingProvider)) return;
    // The keys go to the other person's screen.
    if (_ref.read(remoteControlProvider).controlling != null) return;
    final hold = k.mode == HotkeyMode.hold && s.holdable;
    _down[s] = (k, hold ? _on(s) : null);
    if (!hold) _switch(s);
  }

  void _release(bool Function(HotkeySetting, Hotkey) which) {
    for (final MapEntry(key: s, value: (k, undo)) in _down.entries.toList()) {
      if (!which(s, k)) continue;
      _down.remove(s);
      if (undo == null) continue;
      // A line in progress is finished first.
      _pointers.isEmpty || s.action.group != HotkeyGroup.drawing ? undo() : _waiting.add(undo);
    }
  }

  void _onPointer(PointerEvent e) {
    if (e is PointerDownEvent) _pointers.add(e.pointer);
    if (e is! PointerUpEvent && e is! PointerCancelEvent) return;
    _pointers.remove(e.pointer);
    if (_pointers.isNotEmpty || _waiting.isEmpty) return;
    final undo = [..._waiting];
    _waiting.clear();
    // The canvas gets this event too, maybe after us.
    scheduleMicrotask(() {
      for (final u in undo) {
        u();
      }
    });
  }

  // ---------- Actions ----------

  /// The board in front of me, else (`null`) my own screen.
  String? get _target => _ref.read(drawTargetsProvider).values.lastOrNull;

  bool get _drawing => _target == null ? _ref.read(screenPenProvider) : _state.drawingOn == _target;

  /// Turns drawing on; how to turn it off if it was not on.
  VoidCallback? _startDrawing() {
    if (_drawing) return () {};
    final board = _target;
    if (board == null) {
      if (!_pen.available) return null;
      _pen.start();
      return _pen.stop;
    }
    if (!_draw.toggleDrawing(board)) return null;
    return () {
      // The change of the tool finishes a curve or a polyline; only then the
      // canvas may be closed.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_state.drawingOn == board) _draw.toggleDrawing(board);
      });
      WidgetsBinding.instance.scheduleFrame();
    };
  }

  /// Turns the action on; how to return what was before (`null`: impossible
  /// now).
  VoidCallback? _on(HotkeySetting s) {
    switch (s.action) {
      case DrawModeKey():
        return _startDrawing();
      case DrawBoardKey():
        if (_state.boardOpen) return () {};
        _draw.openBoard(true);
        return () => _draw.openBoard(false);
      case DrawToolKey(:final tool):
        final before = _state.brush.tool;
        final wasOn = _drawing;
        final stop = _startDrawing();
        if (stop == null) return null;
        _draw.setTool(tool);
        return () {
          if (_state.brush.tool == tool) _draw.setTool(before);
          if (!wasOn) stop();
        };
      case MicrophoneKey():
        final audio = _ref.read(selfAudioProvider.notifier);
        final before = _ref.read(selfAudioProvider).mic;
        audio.toggleMic();
        return () {
          // Switched otherwise meanwhile: that stays.
          if (_ref.read(selfAudioProvider).mic != before) audio.toggleMic();
        };
      case DeafenKey() || StreamKey() || StreamPictureKey() || StreamSoundKey() || QuietKey() || WindowKey():
        _switch(s);
        return null;
    }
  }

  ActiveCallController get _call => _ref.read(activeCallProvider.notifier);

  /// What a stream lacks from the start cannot be turned on.
  bool _both(ActiveCall? call) => (call?.sharing ?? false) && _call.sharedMode == ScreenMode.both;

  void _do(Future<void> work) => work.catchError((Object e) => appLog.add('Hotkeys', 'failed: $e'));

  void _switch(HotkeySetting s) {
    switch (s.action) {
      case DrawModeKey() when _drawing:
        final board = _target;
        board == null ? _pen.stop() : _draw.toggleDrawing(board);
      case DrawBoardKey() when _state.boardOpen:
        _draw.openBoard(false);
      case DrawModeKey() || DrawBoardKey():
        _on(s);
      case DrawToolKey(:final tool):
        // The same key again returns what was before it.
        if (_drawing && _state.brush.tool == tool && _switched == tool) {
          _back?.call();
          _back = null;
          _switched = null;
          return;
        }
        final back = _on(s);
        if (back == null) return;
        // From one switched tool to another: the first key of the row knows
        // where to return.
        if (_switched == null || _back == null) _back = back;
        _switched = tool;
      case MicrophoneKey():
        _ref.read(selfAudioProvider.notifier).toggleMic();
      case DeafenKey():
        _ref.read(selfAudioProvider.notifier).toggleDeafen();
      case StreamKey():
        if (_ref.read(activeCallProvider)?.sharing ?? false) {
          _do(_call.stopScreenShare());
        } else {
          _ref.read(desktopShellProvider)?.show();
          _ref.read(screenPickRequestProvider.notifier).ask();
        }
      case StreamPictureKey():
        final call = _ref.read(activeCallProvider);
        if (_both(call)) _do(_call.setScreenPart(video: !call!.screenOn));
      case StreamSoundKey():
        final call = _ref.read(activeCallProvider);
        if (_both(call)) _do(_call.setScreenPart(sound: !call!.screenSound));
      case QuietKey():
        _do(_ref.read(privacyProvider.notifier).toggleQuiet());
      case WindowKey():
        _ref.read(desktopShellProvider)?.toggle();
    }
  }
}

/// Lives as long as the app runs.
final hotkeysProvider = Provider<void>((ref) => ref.onDispose(AppHotkeys(ref).dispose));
