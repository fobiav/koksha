import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// How a compressor changes the volume: what comes in goes from left to right, what comes out from
/// bottom to top, both from [floor] to 0 dB. The dot is the sound right now.
class AppCompressorGraph extends StatelessWidget {
  const AppCompressorGraph({super.key, required this.curve, required this.threshold, required this.input});

  /// Volumes on the way out for the volumes in [levels].
  final List<double> curve;
  final double threshold;

  /// The volume of the sound that comes in, dB.
  final ValueListenable<double> input;

  static const floor = -60.0;
  static final List<double> levels = [for (var v = floor; v <= 0; v++) v];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return SizedBox.square(
      dimension: 150,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(t.radii.s),
        child: ColoredBox(
          color: c.background,
          child: CustomPaint(
            painter: _CurvePainter(
              curve: curve,
              threshold: threshold,
              input: input,
              grid: c.border,
              line: c.accent,
              dot: c.text,
            ),
          ),
        ),
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter({
    required this.curve,
    required this.threshold,
    required this.input,
    required this.grid,
    required this.line,
    required this.dot,
  }) : super(repaint: input);

  final List<double> curve;
  final double threshold;
  final ValueListenable<double> input;
  final Color grid;
  final Color line;
  final Color dot;

  static const _floor = AppCompressorGraph.floor;

  @override
  void paint(Canvas canvas, Size size) {
    double along(double db) => ((db - _floor) / -_floor).clamp(0.0, 1.0);
    Offset at(double from, double to) => Offset(along(from) * size.width, (1 - along(to)) * size.height);

    final thin = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final db in const [-48.0, -36.0, -24.0, -12.0]) {
      canvas
        ..drawLine(at(db, _floor), at(db, 0), thin)
        ..drawLine(at(_floor, db), at(0, db), thin);
    }
    // Without the compressor.
    canvas
      ..drawLine(at(_floor, _floor), at(0, 0), thin)
      ..drawLine(
        at(threshold, _floor),
        at(threshold, 0),
        Paint()
          ..color = line.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
    if (curve.length != AppCompressorGraph.levels.length) return;
    final path = Path();
    for (final (i, from) in AppCompressorGraph.levels.indexed) {
      final p = at(from, curve[i]);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = line,
    );
    final now = input.value;
    if (now <= _floor) return;
    final place = (now - _floor).clamp(0.0, -_floor);
    final i = place.floor().clamp(0, curve.length - 2);
    final out = curve[i] + (curve[i + 1] - curve[i]) * (place - i);
    canvas.drawCircle(at(now, out), 4.5, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      !listEquals(old.curve, curve) ||
      old.threshold != threshold ||
      old.input != input ||
      old.grid != grid ||
      old.line != line ||
      old.dot != dot;
}
