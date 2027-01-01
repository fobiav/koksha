import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'middle.dart';

/// A picture that is brought closer by the wheel (the place under the mouse stays) or by two fingers,
/// and moved while it is larger than its place. The button in the corner puts it back.
class AppZoom extends StatefulWidget {
  const AppZoom({
    super.key,
    this.enabled = true,
    this.drag = true,
    required this.label,
    this.inset = 8,
    required this.child,
  });

  /// Off: the picture is as usual, and the wheel is for what lies in it.
  final bool enabled;

  /// The mouse and the fingers move the picture; otherwise they are for what lies in it.
  final bool drag;

  /// Text of the button, from per cent.
  final String Function(int percent) label;

  /// From the button to the bottom edge.
  final double inset;
  final Widget child;

  static const most = 5.0;

  @override
  State<AppZoom> createState() => _AppZoomState();
}

class _AppZoomState extends State<AppZoom> {
  double _scale = 1;

  /// The top left corner of the picture, from that of the place.
  Offset _at = Offset.zero;

  double _began = 1;

  bool get _near => _scale > 1.005;

  @override
  void didUpdateWidget(AppZoom old) {
    super.didUpdateWidget(old);
    if (!widget.enabled) _reset();
  }

  void _reset() {
    _scale = 1;
    _at = Offset.zero;
  }

  /// [scale] with what was at [before] brought to [to].
  void _set(double scale, Offset before, Offset to) {
    final size = context.size;
    if (size == null) return;
    final next = scale.clamp(1.0, AppZoom.most);
    final at = to - (before - _at) * (next / _scale);
    setState(() {
      _scale = next;
      // No empty margins.
      _at = Offset(at.dx.clamp(size.width * (1 - next), 0), at.dy.clamp(size.height * (1 - next), 0));
    });
  }

  void _wheel(PointerSignalEvent e) {
    if (e is! PointerScrollEvent || e.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      _set(_scale * (e.scrollDelta.dy < 0 ? 1.15 : 1 / 1.15), e.localPosition, e.localPosition);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final on = widget.enabled;
    // The same widgets with and without it: the video below does not start anew.
    return Stack(
      fit: StackFit.expand,
      children: [
        Listener(
          behavior: HitTestBehavior.opaque,
          onPointerSignal: on ? _wheel : null,
          child: RawGestureDetector(
            gestures: {
              if (on && widget.drag)
                ScaleGestureRecognizer: GestureRecognizerFactoryWithHandlers<ScaleGestureRecognizer>(
                  ScaleGestureRecognizer.new,
                  (r) => r
                    // A mouse only moves what is larger than its place: otherwise it may move the window.
                    ..supportedDevices = {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.trackpad,
                      if (_near) ...PointerDeviceKind.values,
                    }
                    ..onStart = ((_) => _began = _scale)
                    ..onUpdate = (d) =>
                        _set(_began * d.scale, d.localFocalPoint - d.focalPointDelta, d.localFocalPoint),
                ),
            },
            child: ClipRect(
              child: LayoutBuilder(
                builder: (context, box) => Transform(
                  transform: Matrix4.translationValues(
                    _at.dx.clamp(box.maxWidth * (1 - _scale), 0),
                    _at.dy.clamp(box.maxHeight * (1 - _scale), 0),
                    0,
                  )..scaleByDouble(_scale, _scale, 1, 1),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
        if (on && _near)
          Positioned(
            right: 8,
            bottom: widget.inset,
            child: AppInk(
              color: const Color(0xAA000000),
              borderRadius: BorderRadius.circular(t.radii.m),
              onTap: () => setState(_reset),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: AppLine(
                  widget.label((_scale * 100).round()),
                  style: t.text.caption.copyWith(color: const Color(0xFFFFFFFF)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
