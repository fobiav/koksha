// Hotkeys of drawing: the drawing mode, the whiteboard and every tool. The keys
// are chosen in settings ([drawHotkeySettings]); each works while held or as a
// switch.
//
// In the app the keys come from the system events. While I share my screen, the
// keys that type nothing are also asked from the core, so they work above other
// programs.

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show DrawTool;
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

class DrawHotkeys {
  DrawHotkeys(this._ref) {
    HardwareKeyboard.instance.addHandler(_onKey);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _life = AppLifecycleListener(onInactive: _onInactive);
    _ref.listen(activeCallProvider.select((c) => c?.screenOn ?? false), (_, sharing) => _watch(sharing));
    _ref.listen(activeCallProvider.select((c) => c == null), (_, none) {
      if (none) _forget();
    });
  }

  final Ref _ref;
  late final AppLifecycleListener _life;

  /// How often the core is asked about the keys while I share my screen.
  static const _poll = Duration(milliseconds: 30);

  /// Pressed now → how to return everything (`null` for a switch).
  final _down = <HotkeySetting, (Hotkey, VoidCallback?)>{};

  /// What a switch returns to when pressed again.
  VoidCallback? _back;
  DrawTool? _switched;

  Timer? _timer;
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

  void _forget() {
    _down.clear();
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
      if (_ref.read(activeCallProvider) == null) return false;
      final pressed = Hotkey.of(e, HotkeyMode.toggle);
      for (final s in drawHotkeySettings.values) {
        final k = _valueOf(s);
        if (k.sameKeys(pressed) && (k.silent || !_typing)) _press(s, k);
      }
    } else if (e is KeyUpEvent) {
      _release((k) => k.key == e.physicalKey.usbHidUsage);
    }
    return false;
  }

  /// Another window took the keyboard: the key will be released there.
  void _onInactive() => _release((k) => _timer == null || !k.silent);

  void _watch(bool sharing) {
    _timer?.cancel();
    _timer = null;
    if (sharing && _ref.read(screenOverlayProvider).supported) {
      _timer = Timer.periodic(_poll, (_) => _ask());
    }
  }

  static const _ctrl = [0x000700E0, 0x000700E4];
  static const _shift = [0x000700E1, 0x000700E5];
  static const _alt = [0x000700E2, 0x000700E6];

  void _ask() {
    final keys = {
      for (final s in drawHotkeySettings.values)
        if (_valueOf(s) case final k when k.assigned && k.silent) s: k,
    };
    if (keys.isEmpty) return;
    final codes = [..._ctrl, ..._shift, ..._alt, for (final k in keys.values) k.key!];
    final down = _ref.read(screenOverlayProvider).keysDown(codes);
    bool any(List<int> of) => of.any((c) => down[codes.indexOf(c)]);
    final (ctrl, shift, alt) = (any(_ctrl), any(_shift), any(_alt));
    for (final MapEntry(key: s, value: k) in keys.entries) {
      final held = down[codes.indexOf(k.key!)];
      if (!held) {
        _release((x) => x.key == k.key);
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

  void _release(bool Function(Hotkey) which) {
    for (final MapEntry(key: s, value: (k, undo)) in _down.entries.toList()) {
      if (!which(k)) continue;
      _down.remove(s);
      if (undo == null) continue;
      // A line in progress is finished first.
      _pointers.isEmpty ? undo() : _waiting.add(undo);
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
        if (_target == null && !ScreenPen.offers(tool)) return null;
        final before = _state.brush.tool;
        final wasOn = _drawing;
        final stop = _startDrawing();
        if (stop == null) return null;
        _draw.setTool(tool);
        return () {
          if (_state.brush.tool == tool) _draw.setTool(before);
          if (!wasOn) stop();
        };
    }
  }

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
    }
  }
}

/// Lives as long as the app runs.
final drawHotkeysProvider = Provider<void>((ref) => ref.onDispose(DrawHotkeys(ref).dispose));
