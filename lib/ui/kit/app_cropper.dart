import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_gap.dart';
import 'app_icon.dart';
import 'app_slider.dart';
import 'app_text.dart';

/// Side of the crop window and side of the finished picture.
const _view = 300.0;
const _out = 512.0;

/// What is visible in the crop window: shift and scale of the picture.
class AppCropController extends ChangeNotifier {
  AppCropController(this.image) {
    _scale = minScale;
    _at = Offset((_view - image.width * _scale) / 2, (_view - image.height * _scale) / 2);
  }

  final ui.Image image;
  late double _scale;
  late Offset _at;

  /// The whole picture covers the window.
  double get minScale => _view / (image.width < image.height ? image.width : image.height);

  /// Zoom: 1…4.
  double get zoom => _scale / minScale;

  void setZoom(double zoom, [Offset at = const Offset(_view / 2, _view / 2)]) {
    final next = minScale * zoom.clamp(1.0, 4.0);
    _at = at - (at - _at) * (next / _scale);
    _scale = next;
    _clamp();
  }

  void drag(Offset delta) {
    _at += delta;
    _clamp();
  }

  void _clamp() {
    _at = Offset(_at.dx.clamp(_view - image.width * _scale, 0.0), _at.dy.clamp(_view - image.height * _scale, 0.0));
    notifyListeners();
  }

  void paint(Canvas canvas, double side) {
    final k = side / _view;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      (_at * k) & (Size(image.width * _scale, image.height * _scale) * k),
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  /// The finished 512×512 picture as PNG.
  Future<Uint8List> export() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, _out, _out));
    paint(canvas, _out);
    final picture = recorder.endRecording();
    final out = await picture.toImage(_out.toInt(), _out.toInt());
    try {
      final data = await out.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      out.dispose();
      picture.dispose();
    }
  }
}

/// Cropping a picture: moved with the mouse, zoomed with the wheel or slider; a
/// preview is shown next to it.
class AppCropper extends StatelessWidget {
  const AppCropper({
    super.key,
    required this.controller,
    required this.previewLabel,
    required this.hint,
    this.square = false,
  });

  final AppCropController controller;
  final String previewLabel;
  final String hint;

  /// A rounded square (server), otherwise a circle.
  final bool square;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    ShapeBorder shape(double side) =>
        square ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(side * 0.29)) : const CircleBorder();
    Widget preview(double side) => ClipPath(
      clipper: ShapeBorderClipper(shape: shape(side)),
      child: CustomPaint(size: Size.square(side), painter: _CropPainter(controller)),
    );
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        SizedBox(
          width: _view,
          child: Column(
            children: [
              Listener(
                onPointerSignal: (e) {
                  if (e is! PointerScrollEvent) return;
                  GestureBinding.instance.pointerSignalResolver.register(e, (_) {
                    controller.setZoom(controller.zoom * (e.scrollDelta.dy < 0 ? 1.08 : 1 / 1.08), e.localPosition);
                  });
                },
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: GestureDetector(
                    onPanUpdate: (d) => controller.drag(d.delta),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(t.radii.m),
                      child: CustomPaint(
                        size: const Size.square(_view),
                        painter: _CropPainter(controller),
                        foregroundPainter: _FramePainter(shape(_view)),
                      ),
                    ),
                  ),
                ),
              ),
              const AppGap.s(),
              Row(
                spacing: 8,
                children: [
                  const AppIcon(AppIcons.search, size: 16, tone: AppIconTone.muted),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: controller,
                      builder: (_, _) =>
                          AppSlider(value: controller.zoom, min: 1, max: 4, onChanged: controller.setZoom),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(
          width: 150,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [AppText.caption(previewLabel), preview(96), preview(48), preview(32), AppText.caption(hint)],
          ),
        ),
      ],
    );
  }
}

class _CropPainter extends CustomPainter {
  _CropPainter(this.controller) : super(repaint: controller);

  final AppCropController controller;

  @override
  void paint(Canvas canvas, Size size) => controller.paint(canvas, size.width);

  @override
  bool shouldRepaint(_CropPainter old) => old.controller != controller;
}

/// Dimming around what will remain.
class _FramePainter extends CustomPainter {
  _FramePainter(this.shape);

  final ShapeBorder shape;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final frame = shape.getOuterPath(rect);
    canvas
      ..drawPath(
        Path.combine(PathOperation.difference, Path()..addRect(rect), frame),
        Paint()..color = const Color(0x99000000),
      )
      ..drawPath(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFFFFFFF),
      );
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.shape != shape;
}
