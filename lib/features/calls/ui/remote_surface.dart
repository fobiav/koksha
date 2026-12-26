import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../ui/kit/kit.dart';
import 'draw_layer.dart';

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
/// screen is controlled, its cursor. The controller sees their own cursor
/// instead, until the sharer takes the mouse.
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
          AppPointer(x: cursor.x, y: cursor.y, text: cursor.shape == CursorShape.text),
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

  /// The own cursor takes the shape of the one on the other computer. A hidden
  /// one stays visible here, so as not to get lost.
  static MouseCursor _cursor(RemoteCursor? c) => switch (c) {
    // An older version: the cursor is in the picture, this one marks the place.
    null => SystemMouseCursors.precise,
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

  bool _move(Offset at, Size size) {
    final r = fitContain(size, widget.aspect);
    if (!r.contains(at)) return false;
    _ctl.move((at.dx - r.left) / r.width, (at.dy - r.top) / r.height);
    return true;
  }

  void _buttonsChanged(int now) {
    for (final b in CtlButton.values) {
      final m = _mask(b);
      if ((now & m) != (_buttons & m)) _ctl.button(b, now & m != 0);
    }
    _buttons = now;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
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
          cursor: _cursor(ref.watch(remoteCursorsProvider.select((c) => c[widget.identity]))),
          onHover: (e) => _move(e.localPosition, size),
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
              if (e is PointerScrollEvent && e.scrollDelta.dy != 0) {
                final n = (e.scrollDelta.dy / 100).round();
                _ctl.wheel(n == 0 ? (e.scrollDelta.dy > 0 ? -1 : 1) : -n);
              }
            },
            child: const SizedBox.expand(),
          ),
        ),
      );
    },
  );
}
