import 'dart:async';
import 'dart:math';
import 'dart:ui' show PointMode;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// Twinkling dots in the place of what is hidden: spoilers, private notifications. What is under
/// them is not drawn at all, so nothing can be made out of a picture of the screen.
class AppDust extends StatelessWidget {
  const AppDust({super.key, this.size = Size.infinite, this.color});

  /// As large as allowed if not given.
  final Size size;

  /// Of the text if not given.
  final Color? color;

  @override
  Widget build(BuildContext context) => DustClock(
    builder: (context, clock) => CustomPaint(
      size: size,
      painter: _DustPainter(clock, color ?? DefaultTextStyle.of(context).style.color ?? context.tokens.colors.text),
    ),
  );
}

class _DustPainter extends CustomPainter {
  _DustPainter(this.clock, this.color) : super(repaint: clock);

  final ValueNotifier<double> clock;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => paintDust(canvas, Offset.zero & size, clock.value, color);

  @override
  bool shouldRepaint(_DustPainter old) => old.clock != clock || old.color != color;
}

/// Seconds for [paintDust]. Stands still where nothing moves (a page that is not seen, movement
/// turned off in the system).
class DustClock extends StatefulWidget {
  const DustClock({super.key, required this.builder});

  final Widget Function(BuildContext context, ValueNotifier<double> clock) builder;

  @override
  State<DustClock> createState() => _DustClockState();
}

class _DustClockState extends State<DustClock> {
  /// Dots are slow: twenty pictures a second are enough.
  static const _step = Duration(milliseconds: 50);

  final _clock = ValueNotifier<double>(0);
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moves = TickerMode.valuesOf(context).enabled && !MediaQuery.disableAnimationsOf(context);
    if (moves == (_timer != null)) return;
    _timer?.cancel();
    _timer = moves ? Timer.periodic(_step, (t) => _clock.value = t.tick * _step.inMilliseconds / 1000) : null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _clock);
}

/// Dots in [area] at [time], seconds. The same area has the same dots.
void paintDust(Canvas canvas, Rect area, double time, Color color) {
  const perPixel = 0.08, most = 1500, lives = 1.4, shades = 4, drift = 3.0;
  final count = min(most, area.width * area.height * perPixel).round();
  final points = List.generate(shades, (_) => <Offset>[]);
  for (var i = 0; i < count; i++) {
    final age = time / lives + _noise(i, 0);
    // A new place for every life.
    final life = age.floor(), part = age - life;
    final x = _noise(i, life * 3 + 1) * area.width + (_noise(i, 5) - 0.5) * drift * part;
    final y = _noise(i, life * 3 + 2) * area.height + (_noise(i, 6) - 0.5) * drift * part;
    final shade = (sin(part * pi) * shades).floor().clamp(0, shades - 1);
    points[shade].add(
      Offset(
        area.left + x.clamp(0.5, max(0.5, area.width - 0.5)),
        area.top + y.clamp(0.5, max(0.5, area.height - 0.5)),
      ),
    );
  }
  for (final (i, some) in points.indexed) {
    canvas.drawPoints(
      PointMode.points,
      some,
      Paint()
        ..color = color.withValues(alpha: color.a * (i + 1) / shades)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.3,
    );
  }
}

/// 0…1, always the same for the same numbers.
double _noise(int a, int b) {
  final v = sin(a * 12.9898 + b * 78.233) * 43758.5453;
  return v - v.floorToDouble();
}

/// Where the [parts] of the text inside [box] lie (from and to, in characters); a part on two lines
/// has two places.
List<Rect> textPlaces(RenderProxyBox box, List<(int, int)> parts) {
  RenderBox? text;
  void find(RenderObject o) {
    if (o is RenderParagraph || o is RenderEditable) text ??= o as RenderBox;
    if (text == null) o.visitChildren(find);
  }

  box.visitChildren(find);
  final found = text;
  if (found == null) return const [];
  final shift = found.localToGlobal(Offset.zero, ancestor: box);
  List<TextBox> boxes(TextSelection s) => switch (found) {
    final RenderParagraph p => p.getBoxesForSelection(s),
    final RenderEditable e => e.getBoxesForSelection(s),
    _ => const [],
  };
  return [
    for (final (from, to) in parts)
      for (final b in boxes(TextSelection(baseOffset: from, extentOffset: to))) b.toRect().shift(shift),
  ];
}

/// Dust over some parts of the text in [child]: their places are asked from the text itself.
class AppTextDust extends StatelessWidget {
  const AppTextDust({super.key, required this.parts, required this.color, required this.child});

  /// From and to, in characters.
  final List<(int, int)> parts;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => DustClock(
    builder: (context, clock) => _TextDust(parts: parts, color: color, clock: clock, child: child),
  );
}

class _TextDust extends SingleChildRenderObjectWidget {
  const _TextDust({required this.parts, required this.color, required this.clock, super.child});

  final List<(int, int)> parts;
  final Color color;
  final ValueNotifier<double> clock;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTextDust(parts, color, clock);

  @override
  void updateRenderObject(BuildContext context, _RenderTextDust renderObject) => renderObject
    ..parts = parts
    ..color = color
    ..markNeedsPaint();
}

class _RenderTextDust extends RenderProxyBox {
  _RenderTextDust(this.parts, this.color, this._clock);

  List<(int, int)> parts;
  Color color;
  final ValueNotifier<double> _clock;

  @override
  bool get isRepaintBoundary => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _clock.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _clock.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    for (final place in textPlaces(this, parts)) {
      paintDust(context.canvas, place.shift(offset), _clock.value, color);
    }
  }
}
