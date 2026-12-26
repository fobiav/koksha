import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// What a drawn cursor looks like.
enum AppPointerLook {
  arrow,

  /// A bar over text.
  text,

  /// These only mark the place.
  dot,
  cross,
  ring,
}

/// A mouse cursor drawn over a picture: [x] and [y] are fractions 0…1 of it.
class AppPointer extends StatelessWidget {
  const AppPointer({
    super.key,
    required this.x,
    required this.y,
    this.look = AppPointerLook.arrow,
    this.scale = 1,
    this.color,
  });

  final double x;
  final double y;
  final AppPointerLook look;
  final double scale;

  /// White by default.
  final Color? color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(painter: _PointerPainter(x, y, look, scale, color ?? Colors.white), size: Size.infinite),
    ),
  );
}

/// Black and white like the system one: it has to be seen on any picture.
class _PointerPainter extends CustomPainter {
  const _PointerPainter(this.x, this.y, this.look, this.scale, this.color);

  final double x;
  final double y;
  final AppPointerLook look;
  final double scale;
  final Color color;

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

  static final _cross = Path()
    ..moveTo(-9, 0)
    ..lineTo(-3, 0)
    ..moveTo(3, 0)
    ..lineTo(9, 0)
    ..moveTo(0, -9)
    ..lineTo(0, -3)
    ..moveTo(0, 3)
    ..lineTo(0, 9);

  @override
  void paint(Canvas canvas, Size size) {
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width;
    canvas
      ..translate(x * size.width, y * size.height)
      ..scale(scale);
    switch (look) {
      case AppPointerLook.text:
        canvas
          ..drawPath(_bar, line(color, 3))
          ..drawPath(_bar, line(Colors.black, 1.2));
      case AppPointerLook.arrow:
        canvas
          ..drawPath(_arrow, line(Colors.black, 2))
          ..drawPath(_arrow, Paint()..color = color);
      case AppPointerLook.dot:
        canvas
          ..drawCircle(Offset.zero, 3, Paint()..color = color)
          ..drawCircle(Offset.zero, 3, line(Colors.black, 1));
      case AppPointerLook.cross:
        canvas
          ..drawPath(_cross, line(Colors.black, 3.5))
          ..drawPath(_cross, line(color, 1.5));
      case AppPointerLook.ring:
        canvas
          ..drawCircle(Offset.zero, 9, line(Colors.black, 3.5))
          ..drawCircle(Offset.zero, 9, line(color, 1.5));
    }
  }

  @override
  bool shouldRepaint(_PointerPainter old) =>
      old.x != x || old.y != y || old.look != look || old.scale != scale || old.color != color;
}

/// A ring that grows and fades where something was pressed: a new one for every other [key].
class AppPressMark extends StatelessWidget {
  const AppPressMark({required Key super.key, required this.x, required this.y, this.color});

  final double x;
  final double y;

  /// Of the accent by default.
  final Color? color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 350),
        builder: (context, t, _) =>
            CustomPaint(painter: _PressPainter(x, y, t, color ?? context.tokens.colors.accent), size: Size.infinite),
      ),
    ),
  );
}

class _PressPainter extends CustomPainter {
  const _PressPainter(this.x, this.y, this.t, this.color);

  final double x;
  final double y;

  /// From 0 to 1.
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    canvas.drawCircle(
      Offset(x * size.width, y * size.height),
      6 + 16 * t,
      Paint()
        ..color = color.withValues(alpha: 1 - t)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_PressPainter old) => old.t != t || old.x != x || old.y != y || old.color != color;
}
