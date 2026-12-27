import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// What the look of an extension draws behind everything ([AppDecor.scene]):
/// colours, circles, stars, snowdrifts. Drawn once and seen through panels with
/// transparent colours. [moving] flies between it and the panels.
class AppScene extends StatelessWidget {
  const AppScene({super.key, this.moving, required this.child});

  final Widget? moving;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scene = context.tokens.decor.scene;
    // The child stays the same widget when the look comes and goes.
    return Stack(
      fit: StackFit.expand,
      children: [
        if (scene != null)
          RepaintBoundary(
            key: const ValueKey('scene'),
            child: CustomPaint(painter: _ScenePainter(scene)),
          ),
        if (scene != null && moving != null) KeyedSubtree(key: const ValueKey('moving'), child: moving!),
        KeyedSubtree(key: const ValueKey('over'), child: child),
      ],
    );
  }
}

/// The ground of a panel that lies over another one: with a scene its own
/// colour is transparent and what is below would be seen.
class AppSolidGround extends StatelessWidget {
  const AppSolidGround({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ColoredBox(
      color: t.decor.scene == null ? t.colors.background.withValues(alpha: 0) : t.colors.background,
      child: child,
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene);

  final AppSceneSpec scene;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final colors = scene.colors;
    final ground = Paint()..color = colors.first;
    if (colors.length > 1) {
      ground.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(rect);
    }
    canvas
      ..save()
      ..clipRect(rect)
      ..drawRect(rect, ground);
    for (final s in scene.shapes) {
      final at = Offset(s.x * size.width, s.y * size.height);
      final line = Paint()
        ..color = s.color
        ..style = s.width > 0 ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = s.width
        ..strokeJoin = StrokeJoin.round;
      switch (s.kind) {
        case AppSceneKind.ring:
          canvas.drawCircle(at, s.size / 2, line);
        case AppSceneKind.star:
          canvas.drawPath(_star(at, s.size / 2), line);
        case AppSceneKind.drift:
          canvas.drawPath(_drift(size, s.size, s.shift), Paint()..color = s.color);
      }
    }
    canvas.restore();
  }

  /// Four rays with hollow sides.
  static Path _star(Offset at, double r) {
    final path = Path()..moveTo(at.dx, at.dy - r);
    for (var i = 1; i <= 4; i++) {
      final a = -math.pi / 2 + i * math.pi / 2;
      final between = a - math.pi / 4;
      final waist = r * 0.16;
      path.quadraticBezierTo(
        at.dx + waist * math.cos(between),
        at.dy + waist * math.sin(between),
        at.dx + r * math.cos(a),
        at.dy + r * math.sin(a),
      );
    }
    return path..close();
  }

  /// Heaps of different widths and heights, as fractions of the height of the drift: they repeat, but
  /// not within one window of an ordinary size.
  static const _heaps = [(1.7, 0.72), (2.1, 1.0), (1.4, 0.62), (1.9, 0.86), (2.4, 0.94), (1.5, 0.7), (2.0, 0.82)];

  static Path _drift(Size size, double height, double shift) {
    var path = Path();
    final whole = _heaps.fold(0.0, (sum, h) => sum + h.$1) * height;
    var x = -shift * whole;
    for (var i = 0; x < size.width; i++) {
      final (width, high) = _heaps[i % _heaps.length];
      final w = width * height, h = high * height;
      if (x + w * 1.2 > 0) {
        // Each heap goes under its neighbours, so there are no holes between them.
        final heap = Rect.fromLTWH(x - w * 0.15, size.height - h, w * 1.3, h * 2);
        path = Path.combine(PathOperation.union, path, Path()..addOval(heap));
      }
      x += w;
    }
    return path;
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.scene != scene;
}
