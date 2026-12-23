import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// An equalizer as a ring around an avatar: [levels] is the volume by frequency
/// (0…1, low to high), the left half mirrors the right.
class AppEqualizer extends StatelessWidget {
  const AppEqualizer({super.key, required this.levels, required this.child});

  final List<double> levels;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    return CustomPaint(painter: _RingPainter(levels, c.success, c.accent), child: child);
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.levels, this.from, this.to);

  final List<double> levels;
  final Color from;
  final Color to;

  static const _bars = 24;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final inner = size.shortestSide / 2 * 1.08;
    final reach = size.shortestSide * 0.26;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = max(2, size.shortestSide * 0.045);
    for (var i = 0; i < _bars; i++) {
      // Low frequencies at the top, high at the bottom, the left is the same as
      // the right.
      final band = i < _bars / 2 ? i : _bars - 1 - i;
      final v = band < levels.length ? levels[band].clamp(0.0, 1.0) : 0.0;
      final angle = -pi / 2 + (i + 0.5) * 2 * pi / _bars;
      final way = Offset(cos(angle), sin(angle));
      paint.color = Color.lerp(from, to, band / (_bars / 2 - 1))!;
      canvas.drawLine(center + way * inner, center + way * (inner + reach * (0.15 + v * 0.85)), paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.levels != levels || old.from != from || old.to != to;
}
