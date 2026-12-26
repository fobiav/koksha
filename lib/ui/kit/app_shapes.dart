import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

enum AppShapeKind { rect, circle, line, text }

/// A simple figure; coordinates are in the units of the drawing.
@immutable
class AppShape {
  const AppShape(
    this.kind, {
    this.points = const [],
    this.size = Size.zero,
    this.radius = 0,
    this.color,
    this.width = 0,
    this.text = '',
  });

  final AppShapeKind kind;

  /// The corner, the centre, the points of a line or the place of a text.
  final List<Offset> points;
  final Size size;

  /// Of a circle or of the corners; for a text, its height.
  final double radius;

  /// `null` is the colour of the text of the theme.
  final Color? color;

  /// Width of the line; 0 fills the figure.
  final double width;
  final String text;
}

/// A drawing of simple figures, stretched to the width.
class AppShapes extends StatelessWidget {
  const AppShapes({super.key, required this.size, required this.shapes, this.onTap});

  final Size size;
  final List<AppShape> shapes;
  final ValueChanged<Offset>? onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = box.maxWidth.isFinite && box.maxWidth < size.width ? box.maxWidth / size.width : 1.0;
      return GestureDetector(
        onTapDown: onTap == null ? null : (d) => onTap!(d.localPosition / scale),
        child: CustomPaint(
          size: size * scale,
          painter: _Painter(
            shapes,
            scale,
            context.tokens.colors.text,
            DefaultTextStyle.of(context).style.merge(context.tokens.text.body),
          ),
        ),
      );
    },
  );
}

class _Painter extends CustomPainter {
  const _Painter(this.shapes, this.scale, this.color, this.style);

  final List<AppShape> shapes;
  final double scale;
  final Color color;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..scale(scale);
    for (final s in shapes) {
      final at = s.points.firstOrNull;
      if (at == null) continue;
      final pen = Paint()
        ..color = s.color ?? color
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = s.width
        ..style = s.width > 0 ? PaintingStyle.stroke : PaintingStyle.fill;
      switch (s.kind) {
        case AppShapeKind.rect:
          canvas.drawRRect(RRect.fromRectAndRadius(at & s.size, Radius.circular(s.radius)), pen);
        case AppShapeKind.circle:
          canvas.drawCircle(at, s.radius, pen);
        case AppShapeKind.line:
          canvas.drawPath(Path()..addPolygon(s.points, false), pen);
        case AppShapeKind.text:
          (TextPainter(
              text: TextSpan(
                text: s.text,
                style: style.copyWith(color: s.color ?? color, fontSize: s.radius),
              ),
              textDirection: TextDirection.ltr,
            )
            ..layout()
            ..paint(canvas, at)
            ..dispose());
      }
    }
  }

  @override
  bool shouldRepaint(_Painter old) => old.shapes != shapes || old.scale != scale || old.color != color;
}
