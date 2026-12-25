import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

enum AppParticlesWay { fall, rise, burst }

/// Emoji flying over the app: snow, bubbles, confetti. Only drawn: the mouse
/// goes through.
class AppParticles extends StatefulWidget {
  const AppParticles({
    super.key,
    required this.way,
    required this.emoji,
    this.count = 30,
    this.speed = 1,
    this.size = 20,
    this.opacity = 1,
  });

  static const maxCount = 80;

  final AppParticlesWay way;
  final List<String> emoji;
  final int count;

  /// 1 crosses the window in about ten seconds.
  final double speed;
  final double size;
  final double opacity;

  @override
  State<AppParticles> createState() => _AppParticlesState();
}

class _AppParticlesState extends State<AppParticles> with SingleTickerProviderStateMixin {
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker;
  List<TextPainter> _pictures = const [];

  @override
  void initState() {
    super.initState();
    _prepare();
    _ticker = createTicker((t) => _time.value = t.inMicroseconds / 1e6)..start();
  }

  @override
  void didUpdateWidget(AppParticles old) {
    super.didUpdateWidget(old);
    if (old.emoji.join() != widget.emoji.join() || old.size != widget.size) _prepare();
  }

  void _prepare() {
    for (final p in _pictures) {
      p.dispose();
    }
    _pictures = [
      for (final e in widget.emoji)
        TextPainter(
          text: TextSpan(
            text: e,
            style: TextStyle(
              fontSize: widget.size,
              color: Colors.white.withValues(alpha: widget.opacity),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    for (final p in _pictures) {
      p.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _Flight(_time, _pictures, widget)),
    ),
  );
}

class _Flight extends CustomPainter {
  _Flight(this.time, this.pictures, this.of) : super(repaint: time);

  final ValueNotifier<double> time;
  final List<TextPainter> pictures;
  final AppParticles of;

  @override
  void paint(Canvas canvas, Size size) {
    if (pictures.isEmpty) return;
    final t = time.value * of.speed;
    for (var i = 0; i < min(of.count, AppParticles.maxCount); i++) {
      // The same number always gives the same flight.
      final r = Random(i);
      final (x, start, pace, sway) = (
        r.nextDouble(),
        r.nextDouble(),
        0.07 + r.nextDouble() * 0.07,
        r.nextDouble() * 2 * pi,
      );
      final Offset at;
      if (of.way == AppParticlesWay.burst) {
        final far = t * (0.3 + start * 0.7) * size.shortestSide;
        at = size.center(Offset(cos(sway) * far, sin(sway) * far + t * t * 260 - t * 200));
      } else {
        final part = (start + t * pace) % 1;
        final y = of.way == AppParticlesWay.fall ? part : 1 - part;
        at = Offset(x * size.width + sin(t + sway) * 24, -of.size * 2 + y * (size.height + of.size * 4));
      }
      if (at.dy < size.height + of.size && at.dy > -of.size * 2) pictures[i % pictures.length].paint(canvas, at);
    }
  }

  @override
  bool shouldRepaint(_Flight old) => old.of != of || old.pictures != pictures;
}
