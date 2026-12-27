import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Lines the look of an extension draws around a place ([AppDecor.frames]). They
/// lie over [child] and take no space, so nothing moves with them.
class AppFrame extends StatelessWidget {
  const AppFrame({
    super.key,
    required this.place,
    this.shown = true,
    this.borderRadius = BorderRadius.zero,
    this.child,
  });

  final AppFramePlace place;

  /// `false`: this one of the place has no lines now, for example a row that is not chosen.
  final bool shown;
  final BorderRadius borderRadius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final spec = shown ? context.tokens.decor.frames[place] : null;
    return CustomPaint(
      foregroundPainter: spec == null
          ? null
          : _FramePainter(spec, borderRadius, above: place == AppFramePlace.panel || place == AppFramePlace.voice),
      child: child,
    );
  }
}

const _dash = 7.0;
const _space = 5.0;

/// [path] in dashes; a closed one has a whole number of them.
void _paintDashed(Canvas canvas, Path path, Paint paint) {
  for (final m in path.computeMetrics()) {
    final count = math.max(1, (m.length / (_dash + _space)).round());
    final step = m.length / count;
    for (var i = 0; i < count; i++) {
      canvas.drawPath(m.extractPath(i * step, i * step + step * _dash / (_dash + _space)), paint);
    }
  }
}

Paint _pen(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

class _FramePainter extends CustomPainter {
  _FramePainter(this.spec, this.radius, {required this.above});

  final AppFrameSpec spec;
  final BorderRadius radius;

  /// Only the line above.
  final bool above;

  @override
  void paint(Canvas canvas, Size size) {
    final half = spec.width / 2;
    if (above) {
      final path = Path()
        ..moveTo(0, half)
        ..lineTo(size.width, half);
      if (spec.line case final c?) canvas.drawPath(path, _pen(c, spec.width));
      if (spec.dash case final c?) _paintDashed(canvas, path, _pen(c, spec.width));
      return;
    }
    final box = radius.toRRect(Offset.zero & size);
    if (spec.line case final c?) canvas.drawRRect(box.deflate(half), _pen(c, spec.width));
    if (spec.dash case final c?) {
      // Without a solid line the dashes lie on the edge itself.
      final out = spec.line == null && spec.gap == 0 ? -half : spec.gap + half;
      _paintDashed(canvas, Path()..addRRect(box.inflate(out)), _pen(c, spec.width));
    }
  }

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_FramePainter old) => old.spec != spec || old.radius != radius || old.above != above;
}

/// The border of a field in dashes, for [AppFramePlace.search].
class AppDashedInputBorder extends OutlineInputBorder {
  const AppDashedInputBorder({super.borderSide, super.borderRadius});

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) => _paintDashed(
    canvas,
    Path()..addRRect(borderRadius.toRRect(rect).deflate(borderSide.width / 2)),
    _pen(borderSide.color, borderSide.width),
  );
}
