import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'app_dust.dart' show textPlaces;

/// Filled marks behind some parts of the text in [child].
class AppTextMarks extends SingleChildRenderObjectWidget {
  const AppTextMarks({super.key, required this.parts, required this.color, required this.radius, super.child});

  /// From and to, in characters.
  final List<(int, int)> parts;
  final Color color;
  final double radius;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTextMarks(parts, color, radius);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) => (renderObject as _RenderTextMarks)
    ..parts = parts
    ..color = color
    ..radius = radius
    ..markNeedsPaint();
}

class _RenderTextMarks extends RenderProxyBox {
  _RenderTextMarks(this.parts, this.color, this.radius);

  List<(int, int)> parts;
  Color color;
  double radius;

  /// How far a mark goes over the ends of the word, into the spaces around it.
  static const _over = 2.0;

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final place in textPlaces(this, parts)) {
      final around = Rect.fromLTRB(place.left - _over, place.top, place.right + _over, place.bottom);
      context.canvas.drawRRect(
        RRect.fromRectAndRadius(around.shift(offset), Radius.circular(radius)),
        Paint()..color = color,
      );
    }
    super.paint(context, offset);
  }
}
