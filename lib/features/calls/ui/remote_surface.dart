import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';

/// A transparent layer over someone's stream that I control: mouse and keyboard
/// go to the sharer. Coordinates are fractions of the stream picture (fitted
/// into the tile with its proportions kept), nothing outside the picture.
class RemoteControlSurface extends ConsumerStatefulWidget {
  const RemoteControlSurface({super.key, required this.aspect});

  /// Proportions of the stream (width / height).
  final double aspect;

  @override
  ConsumerState<RemoteControlSurface> createState() => _RemoteControlSurfaceState();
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

  RemoteControlController get _ctl => ref.read(remoteControlProvider.notifier);

  @override
  void initState() {
    super.initState();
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
    _focus.dispose();
    super.dispose();
  }

  static int _mask(CtlButton b) => switch (b) {
    CtlButton.left => kPrimaryButton,
    CtlButton.right => kSecondaryButton,
    CtlButton.middle => kMiddleMouseButton,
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
        onKeyEvent: (node, e) {
          final hid = e.physicalKey.usbHidUsage;
          if (e is KeyDownEvent || e is KeyRepeatEvent) {
            _ctl.key(hid, true);
          } else if (e is KeyUpEvent) {
            _ctl.key(hid, false);
          }
          return KeyEventResult.handled;
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.precise,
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
