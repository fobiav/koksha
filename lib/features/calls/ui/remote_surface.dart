import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'draw_layer.dart';

/// The button beside the one that ends control: whose cursor is seen. `null` while an extension has
/// chosen it.
AppTileTool? cursorTool(BuildContext context, WidgetRef ref, L10n l) {
  final now = ref.watch(controlTuningProvider).cursor;
  if (ref.read(controlTuningProvider.notifier).cursorTaken) return null;
  final setting = controlCursorSetting;
  return AppTileTool.menu(
    icon: AppIcons.cursor,
    tooltip: setting.title(l),
    onMenu: (at) async {
      final chosen = await showAppMenu<ControlCursor>(context, at, [
        for (final o in setting.options) AppMenuItem(o.value, o.label(l), selected: o.value == now),
      ]);
      if (chosen != null && context.mounted) ref.read(settingsProvider.notifier).set(setting, chosen);
    },
  );
}

/// A transparent layer over someone's stream that I control: mouse and keyboard
/// go to the sharer. Coordinates are fractions of the stream picture (fitted
/// into the tile with its proportions kept), nothing outside the picture.
class RemoteControlSurface extends ConsumerStatefulWidget {
  const RemoteControlSurface({super.key, required this.identity, required this.aspect});

  /// Whose stream it is.
  final String identity;

  /// Proportions of the stream (width / height).
  final double aspect;

  @override
  ConsumerState<RemoteControlSurface> createState() => _RemoteControlSurfaceState();
}

/// What lies over the picture of someone's stream: drawings and, while the
/// screen is controlled and its cursor is not in the picture, the cursor. The
/// controller sees their own one instead, until the sharer takes the mouse.
class StreamLayers extends ConsumerWidget {
  const StreamLayers({super.key, required this.identity, this.drawing = false});

  final String identity;

  /// Whether one can draw here.
  final bool drawing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(remoteControlProvider.select((s) => s.controlling == identity));
    final cursor = ref.watch(remoteCursorsProvider.select((c) => c[identity]));
    return Stack(
      fit: StackFit.expand,
      children: [
        CallDrawLayer(board: screenBoard(identity), interactive: drawing),
        if (cursor != null && cursor.shape != CursorShape.none && (!mine || cursor.own))
          AppPointer(
            x: cursor.x,
            y: cursor.y,
            look: cursor.shape == CursorShape.text ? AppPointerLook.text : AppPointerLook.arrow,
          ),
      ],
    );
  }
}

/// Where inside [box] the picture with proportions [aspect] lies (fitted in the
/// centre).
Rect fitContain(Size box, double aspect) {
  if (box.isEmpty || aspect <= 0) return Offset.zero & box;
  final w = box.width / box.height > aspect ? box.height * aspect : box.width;
  final h = w / aspect;
  return Rect.fromLTWH((box.width - w) / 2, (box.height - h) / 2, w, h);
}

class _RemoteControlSurfaceState extends ConsumerState<RemoteControlSurface> {
  final _focus = FocusNode(debugLabel: 'remote-control');
  int _buttons = 0;
  final _keys = <int>{};

  /// Where the own cursor is, fractions of the picture; `null`: not over it.
  final _at = ValueNotifier<Offset?>(null);

  /// It has not moved for so long that it is not shown.
  bool _still = false;
  Timer? _stillTimer;

  /// The last press: its number and place.
  (int, Offset)? _press;

  /// Parts of a notch of the wheel that have not been sent yet.
  double _wheel = 0;
  late final AppLifecycleListener _window;

  RemoteControlController get _ctl => ref.read(remoteControlProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Their release goes to another window then.
    _window = AppLifecycleListener(onInactive: _releaseKeys);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    // Release what is still pressed, so nothing gets stuck for the sharer.
    for (final b in CtlButton.values) {
      if (_buttons & _mask(b) != 0) _ctl.button(b, false);
    }
    _releaseKeys();
    _window.dispose();
    _focus.dispose();
    _at.dispose();
    _stillTimer?.cancel();
    super.dispose();
  }

  void _releaseKeys() {
    for (final hid in _keys) {
      _ctl.key(hid, false);
    }
    _keys.clear();
  }

  static int _mask(CtlButton b) => switch (b) {
    CtlButton.left => kPrimaryButton,
    CtlButton.right => kSecondaryButton,
    CtlButton.middle => kMiddleMouseButton,
  };

  /// While the other cursor is in the picture, the own one is hidden. Otherwise
  /// it takes the shape of that one; a hidden one stays visible here, so as not
  /// to get lost.
  static MouseCursor _cursor(RemoteCursor? c, ControlTuning tuning) => switch (c) {
    _ when tuning.shape != ControlShape.system => SystemMouseCursors.none,
    null when tuning.cursor == ControlCursor.theirs => SystemMouseCursors.none,
    null => SystemMouseCursors.basic,
    RemoteCursor(own: true) => SystemMouseCursors.basic,
    RemoteCursor(:final shape) => switch (shape) {
      CursorShape.none || CursorShape.arrow => SystemMouseCursors.basic,
      CursorShape.hand => SystemMouseCursors.click,
      CursorShape.text => SystemMouseCursors.text,
      CursorShape.wait => SystemMouseCursors.wait,
      CursorShape.progress => SystemMouseCursors.progress,
      CursorShape.cross => SystemMouseCursors.precise,
      CursorShape.move => SystemMouseCursors.allScroll,
      CursorShape.leftRight => SystemMouseCursors.resizeLeftRight,
      CursorShape.upDown => SystemMouseCursors.resizeUpDown,
      CursorShape.diagonal => SystemMouseCursors.resizeUpLeftDownRight,
      CursorShape.antiDiagonal => SystemMouseCursors.resizeUpRightDownLeft,
      CursorShape.forbidden => SystemMouseCursors.forbidden,
      CursorShape.help => SystemMouseCursors.help,
    },
  };

  static AppPointerLook? _look(ControlShape shape) => switch (shape) {
    ControlShape.system => null,
    ControlShape.arrow => AppPointerLook.arrow,
    ControlShape.dot => AppPointerLook.dot,
    ControlShape.cross => AppPointerLook.cross,
    ControlShape.ring => AppPointerLook.ring,
  };

  /// The cursor is in use: it is seen, and the time until it disappears begins anew.
  void _awake() {
    _stillTimer?.cancel();
    if (_still) setState(() => _still = false);
    if (ref.read(controlTuningProvider).still case final after?) {
      _stillTimer = Timer(after, () => setState(() => _still = true));
    }
  }

  void _turn(double dy) {
    final speed = ref.read(controlTuningProvider).wheel;
    final notches = (dy / 100).round();
    _wheel += -(notches == 0 ? dy.sign : notches) * speed;
    final whole = _wheel.truncate();
    _wheel -= whole;
    _ctl.wheel(whole);
  }

  bool _move(Offset at, Size size) {
    _awake();
    final r = fitContain(size, widget.aspect);
    if (!r.contains(at)) {
      _at.value = null;
      return false;
    }
    final place = Offset((at.dx - r.left) / r.width, (at.dy - r.top) / r.height);
    _at.value = place;
    _ctl.move(place.dx, place.dy);
    return true;
  }

  void _buttonsChanged(int now) {
    for (final b in CtlButton.values) {
      final m = _mask(b);
      if ((now & m) == (_buttons & m)) continue;
      final down = now & m != 0;
      _ctl.button(b, down);
      if (_at.value case final at? when down && ref.read(controlTuningProvider).presses) {
        setState(() => _press = ((_press?.$1 ?? 0) + 1, at));
      }
    }
    _buttons = now;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      final tuning = ref.watch(controlTuningProvider);
      final cursor = _cursor(ref.watch(remoteCursorsProvider.select((c) => c[widget.identity])), tuning);
      return Focus(
        focusNode: _focus,
        onFocusChange: (on) => on ? null : _releaseKeys(),
        onKeyEvent: (node, e) {
          final hid = e.physicalKey.usbHidUsage;
          if (e is KeyUpEvent) {
            _keys.remove(hid);
            _ctl.key(hid, false);
          } else {
            _keys.add(hid);
            _ctl.key(hid, true);
          }
          return KeyEventResult.handled;
        },
        child: MouseRegion(
          onHover: (e) => _move(e.localPosition, size),
          onExit: (_) => _at.value = null,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              _focus.requestFocus();
              if (_move(e.localPosition, size)) _buttonsChanged(e.buttons == 0 ? kPrimaryButton : e.buttons);
            },
            onPointerMove: (e) {
              _move(e.localPosition, size);
              _buttonsChanged(e.buttons);
            },
            onPointerUp: (e) => _buttonsChanged(e.buttons),
            onPointerCancel: (_) => _buttonsChanged(0),
            onPointerSignal: (e) {
              if (e is PointerScrollEvent && e.scrollDelta.dy != 0) _turn(e.scrollDelta.dy);
            },
            // Only over the picture: beside it the cursor is as usual.
            child: Stack(
              children: [
                const SizedBox.expand(),
                Positioned.fromRect(
                  rect: fitContain(size, widget.aspect),
                  child: MouseRegion(
                    cursor: _still ? SystemMouseCursors.none : cursor,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_press case (final n, final at) when tuning.presses)
                          AppPressMark(key: ValueKey(n), x: at.dx, y: at.dy, color: tuning.color),
                        if (_look(tuning.shape) case final look? when !_still)
                          ValueListenableBuilder(
                            valueListenable: _at,
                            builder: (_, at, _) => at == null
                                ? const SizedBox.shrink()
                                : AppPointer(x: at.dx, y: at.dy, look: look, scale: tuning.scale, color: tuning.color),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
