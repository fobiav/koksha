import 'dart:ui' as ui;

import 'package:flutter/services.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';

/// The mark of the app: a white K in a circle. The letter is an outline taken from a font and not a
/// text: a text stands by the rules of its line, not in the middle, and is smoothed with colours. The
/// pictures of the icons are made from the same drawing (`tool/icons_test.dart`).
class AppMark extends LeafRenderObjectWidget {
  const AppMark({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  /// Of the icons outside the app.
  static const usual = Color(0xFF5288C1);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMark(size, color, MediaQuery.devicePixelRatioOf(context));

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderMark).set(size, color, MediaQuery.devicePixelRatioOf(context));
}

class _RenderMark extends RenderBox {
  _RenderMark(this._size, this._color, this._ratio);

  double _size;
  Color _color;
  double _ratio;

  void set(double size, Color color, double ratio) {
    if (size != _size) markNeedsLayout();
    if (color != _color || ratio != _ratio) markNeedsPaint();
    _size = size;
    _color = color;
    _ratio = ratio;
  }

  @override
  bool get sizedByParent => false;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(Size.square(_size));

  @override
  void performLayout() => size = computeDryLayout(constraints);

  @override
  void paint(PaintingContext context, Offset offset) {
    // By whole pixels of the screen, whatever its scale is.
    final screen = localToGlobal(Offset.zero) * _ratio;
    final shift = Offset(screen.dx.roundToDouble(), screen.dy.roundToDouble()) - screen;
    context.canvas
      ..save()
      ..translate(offset.dx + shift.dx / _ratio, offset.dy + shift.dy / _ratio)
      ..scale(1 / _ratio);
    paintMark(context.canvas, (_size * _ratio).round(), _color);
    context.canvas.restore();
  }
}

/// The outline of the bold K of Inter, in the units of the font.
final _letter = Path()
  ..moveTo(226, 1153)
  ..lineTo(226, 875)
  ..quadraticBezierTo(271, 792, 315, 722)
  ..quadraticBezierTo(360, 652, 412, 581)
  ..quadraticBezierTo(465, 511, 534, 428)
  ..lineTo(898, 0)
  ..lineTo(1271, 0)
  ..lineTo(642, 728)
  ..lineTo(617, 719)
  ..close()
  ..moveTo(0, 1490)
  ..lineTo(0, 0)
  ..lineTo(306, 0)
  ..lineTo(306, 407)
  ..lineTo(300, 787)
  ..lineTo(306, 936)
  ..lineTo(306, 1490)
  ..close()
  ..moveTo(926, 1490)
  ..lineTo(485, 818)
  ..lineTo(677, 590)
  ..lineTo(1287, 1490)
  ..close();
const _letterSize = Size(1287, 1490);

/// [size] is in pixels. The letter begins and ends at whole pixels, as far from the top of the circle
/// as from the bottom.
void paintMark(Canvas canvas, int size, Color color) {
  final middle = size / 2;
  // As even or odd as the circle, or the same number of pixels could not be left on both sides.
  final height = 2.0 * ((size * 0.46 - size % 2) / 2).round() + size % 2;
  final scale = height / _letterSize.height;
  canvas
    ..drawCircle(Offset(middle, middle), middle, Paint()..color = color)
    ..save()
    ..translate((middle - _letterSize.width * scale / 2).roundToDouble(), middle - height / 2)
    ..scale(scale)
    ..drawPath(_letter, Paint()..color = const Color(0xFFFFFFFF))
    ..restore();
}

/// The mark as a picture (PNG) of [size] pixels.
Future<Uint8List> markPng(int size, {Color color = AppMark.usual}) async {
  final recorder = ui.PictureRecorder();
  paintMark(Canvas(recorder), size, color);
  final image = await recorder.endRecording().toImage(size, size);
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
