import 'package:material_ui/material_ui.dart';

/// A mouse cursor drawn over a picture: [x] and [y] are fractions 0…1 of it.
class AppPointer extends StatelessWidget {
  const AppPointer({super.key, required this.x, required this.y, this.text = false});

  final double x;
  final double y;

  /// Over text: a bar instead of an arrow.
  final bool text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(painter: _PointerPainter(x, y, text), size: Size.infinite),
    ),
  );
}

/// Black and white like the system one: it has to be seen on any picture.
class _PointerPainter extends CustomPainter {
  const _PointerPainter(this.x, this.y, this.text);

  final double x;
  final double y;
  final bool text;

  /// The arrow with its tip at zero.
  static final _arrow = Path()
    ..addPolygon(const [
      Offset.zero,
      Offset(0, 17),
      Offset(4, 13.2),
      Offset(6.6, 19),
      Offset(9.2, 17.9),
      Offset(6.7, 12.2),
      Offset(12.2, 12.2),
    ], true);

  static final _bar = Path()
    ..moveTo(-3, -8)
    ..lineTo(3, -8)
    ..moveTo(0, -8)
    ..lineTo(0, 8)
    ..moveTo(-3, 8)
    ..lineTo(3, 8);

  @override
  void paint(Canvas canvas, Size size) {
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width;
    canvas.translate(x * size.width, y * size.height);
    if (text) {
      canvas
        ..drawPath(_bar, line(Colors.white, 3))
        ..drawPath(_bar, line(Colors.black, 1.2));
    } else {
      canvas
        ..drawPath(_arrow, line(Colors.black, 2))
        ..drawPath(_arrow, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.x != x || old.y != y || old.text != text;
}
