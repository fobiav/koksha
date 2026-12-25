import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_drag_select.dart';
import 'app_press_area.dart';
import 'middle.dart';

/// An equalizer point: around [hz] the sound changes by [gain] dB; the bigger
/// [q], the narrower the place.
@immutable
class EqPoint {
  const EqPoint(this.hz, this.gain, [this.q = 2]);

  final double hz;
  final double gain;
  final double q;

  static const minGain = -36.0;
  static const maxGain = 12.0;

  /// The widest and the narrowest place.
  static const minQ = 0.4;
  static const maxQ = 16.0;

  @override
  bool operator ==(Object other) => other is EqPoint && other.hz == hz && other.gain == gain && other.q == q;

  @override
  int get hashCode => Object.hash(hz, gain, q);
}

/// What the graph shows, dB by frequency in equal steps of pitch.
class FrequencyView {
  const FrequencyView({this.sound = const [], this.result = const [], this.noise = const [], this.curve = const []});

  /// The sound as it is and after the processing.
  final List<double> sound;
  final List<double> result;

  /// The part of the sound that never stops.
  final List<double> noise;

  /// How the filters change the sound.
  final List<double> curve;
}

/// Sound by frequency and an equalizer over it: a press on an empty place adds
/// a point, dragging moves it, a double press removes, the wheel changes the
/// width.
class AppFrequencyGraph extends StatefulWidget {
  const AppFrequencyGraph({
    super.key,
    required this.view,
    required this.points,
    required this.selected,
    required this.onSelect,
    required this.onChanged,
    this.maxPoints = 8,
  });

  final ValueListenable<FrequencyView> view;
  final List<EqPoint> points;
  final int? selected;
  final ValueChanged<int?> onSelect;

  /// `null`: the equalizer is off, only the sound is shown.
  final ValueChanged<List<EqPoint>>? onChanged;
  final int maxPoints;

  static const height = 220.0;

  @override
  State<AppFrequencyGraph> createState() => _AppFrequencyGraphState();
}

class _AppFrequencyGraphState extends State<AppFrequencyGraph> {
  int? _drag;
  Duration? _lastDown;
  int? _lastPoint;

  static const _reach = 16.0;

  int? _at(Offset p, Size size) {
    int? best;
    var distance = _reach;
    for (final (i, point) in widget.points.indexed) {
      final d = (_Scale.point(point, size) - p).distance;
      if (d <= distance) (best, distance) = (i, d);
    }
    return best;
  }

  void _down(PointerDownEvent e, Size size) {
    final change = widget.onChanged;
    if (change == null || e.buttons & kPrimaryButton == 0) return;
    final hit = _at(e.localPosition, size);
    // A double press is counted here: a gesture would delay every press.
    final again = hit != null && hit == _lastPoint && _lastDown != null && e.timeStamp - _lastDown! < kDoubleTapTimeout;
    _lastDown = e.timeStamp;
    if (again) {
      _drag = _lastPoint = null;
      widget.onSelect(null);
      change([...widget.points]..removeAt(hit));
      return;
    }
    if (hit == null && widget.points.length >= widget.maxPoints) return;
    _drag = _lastPoint = hit ?? widget.points.length;
    if (hit == null) change([...widget.points, _Scale.value(e.localPosition, size, 2)]);
    widget.onSelect(_drag);
  }

  void _move(Offset p, Size size) {
    final i = _drag;
    if (i == null || i >= widget.points.length) return;
    // A drag is not the first half of a double press.
    _lastPoint = null;
    widget.onChanged?.call([...widget.points]..[i] = _Scale.value(p, size, widget.points[i].q));
  }

  void _wheel(PointerSignalEvent e, Size size) {
    if (e is! PointerScrollEvent || widget.onChanged == null) return;
    final i = _at(e.localPosition, size);
    if (i == null) return;
    // Over a point the wheel changes it and does not scroll the page.
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      final p = widget.points[i];
      final q = (p.q * (e.scrollDelta.dy > 0 ? 1 / 1.2 : 1.2)).clamp(EqPoint.minQ, EqPoint.maxQ).toDouble();
      widget.onSelect(i);
      widget.onChanged?.call([...widget.points]..[i] = EqPoint(p.hz, p.gain, q));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final label = DefaultTextStyle.of(context).style
        .merge(t.text.caption)
        .copyWith(color: t.colors.textMuted, fontSize: 10);
    return MetaData(
      metaData: AppDragZone.own,
      child: SizedBox(
        height: AppFrequencyGraph.height,
        child: LayoutBuilder(
          builder: (_, box) {
            final size = box.biggest;
            return Listener(
              onPointerSignal: (e) => _wheel(e, size),
              onPointerDown: (e) => _down(e, size),
              onPointerUp: (_) => _drag = null,
              onPointerCancel: (_) => _drag = null,
              onPointerMove: (e) => _move(e.localPosition, size),
              child: RawGestureDetector(
                // Takes the finger from the page: otherwise it would scroll.
                behavior: HitTestBehavior.opaque,
                gestures: {
                  if (widget.onChanged != null)
                    EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                      EagerGestureRecognizer.new,
                      (_) {},
                    ),
                },
                child: MouseRegion(
                  cursor: widget.onChanged == null ? MouseCursor.defer : SystemMouseCursors.precise,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(t.radii.m),
                    child: CustomPaint(
                      size: size,
                      painter: _GraphPainter(
                        widget.view,
                        widget.points,
                        widget.selected,
                        widget.onChanged != null,
                        t,
                        label,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Places on the graph.
abstract final class _Scale {
  static const minHz = 20.0;
  static const maxHz = 20000.0;

  /// Sound volume from the bottom to the top, dB.
  static const quiet = -100.0;
  static const loud = 0.0;

  static double x(double hz, Size size) => log(hz / minHz) / log(maxHz / minHz) * size.width;

  static double gainY(double gain, Size size) {
    const pad = 10.0;
    final part = (EqPoint.maxGain - gain) / (EqPoint.maxGain - EqPoint.minGain);
    return pad + part * (size.height - 2 * pad);
  }

  static double soundY(double db, Size size) => ((loud - db) / (loud - quiet)).clamp(0.0, 1.0) * size.height;

  static Offset point(EqPoint p, Size size) => Offset(x(p.hz, size), gainY(p.gain, size));

  static EqPoint value(Offset at, Size size, double q) {
    final hz = minHz * pow(maxHz / minHz, (at.dx / size.width).clamp(0.0, 1.0));
    final zero = gainY(0, size);
    final perDb = gainY(-1, size) - zero;
    final gain = ((zero - at.dy) / perDb).clamp(EqPoint.minGain, EqPoint.maxGain);
    return EqPoint(hz.roundToDouble(), (gain * 2).roundToDouble() / 2, q);
  }
}

class _GraphPainter extends CustomPainter {
  _GraphPainter(this.view, this.points, this.selected, this.enabled, this.t, this.label) : super(repaint: view);

  final ValueListenable<FrequencyView> view;
  final List<EqPoint> points;
  final int? selected;
  final bool enabled;
  final AppTokens t;
  final TextStyle label;

  static const _hz = [50, 100, 200, 500, 1000, 2000, 5000, 10000];

  Path _line(List<double> values, Size size, double Function(double) y) {
    final path = Path();
    for (final (i, v) in values.indexed) {
      final x = size.width * i / (values.length - 1);
      i == 0 ? path.moveTo(x, y(v)) : path.lineTo(x, y(v));
    }
    return path;
  }

  void _label(Canvas canvas, String text, Offset at) {
    final p = TextPainter(
      text: TextSpan(text: text, style: label),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, at);
    p.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = t.colors;
    canvas.drawRect(Offset.zero & size, Paint()..color = c.background);
    final grid = Paint()..color = c.borderStrong.withValues(alpha: 0.5);
    for (final hz in _hz) {
      final x = _Scale.x(hz.toDouble(), size);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
      _label(canvas, hz < 1000 ? '$hz' : '${hz ~/ 1000}k', Offset(x + 3, size.height - 15));
    }
    for (var g = EqPoint.maxGain; g > EqPoint.minGain; g -= 12) {
      final y = _Scale.gainY(g, size);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), g == 0 ? (Paint()..color = c.borderStrong) : grid);
      _label(canvas, g > 0 ? '+${g.round()}' : '${g.round()}', Offset(3, y + 1));
    }

    final v = view.value;
    double sound(double db) => _Scale.soundY(db, size);
    if (v.sound.length > 1) {
      final area = _line(v.sound, size, sound)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(area, Paint()..color = c.textMuted.withValues(alpha: 0.35));
    }
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round;
    if (v.result.length > 1) canvas.drawPath(_line(v.result, size, sound), stroke(c.success, 1.5));
    if (v.noise.length > 1) canvas.drawPath(_line(v.noise, size, sound), stroke(c.warning, 1.5));
    if (v.curve.length > 1) {
      canvas.drawPath(_line(v.curve, size, (g) => _Scale.gainY(g, size)), stroke(c.accent, 2));
    }
    for (final (i, p) in points.indexed) {
      final at = _Scale.point(p, size);
      final color = enabled ? c.accent : c.textFaint;
      if (i == selected) canvas.drawCircle(at, 11, Paint()..color = color.withValues(alpha: 0.35));
      canvas
        ..drawCircle(at, 7, Paint()..color = color)
        ..drawCircle(at, 7, stroke(c.onAccent, 1.5));
    }
  }

  @override
  bool shouldRepaint(_GraphPainter old) =>
      old.view != view ||
      !listEquals(old.points, points) ||
      old.selected != selected ||
      old.enabled != enabled ||
      old.t != t ||
      old.label != label;
}

/// What the lines of [AppFrequencyGraph] mean.
class AppFrequencyLegend extends StatelessWidget {
  const AppFrequencyLegend({super.key, required this.sound, required this.result, required this.noise});

  final String sound;
  final String result;
  final String noise;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Wrap(
      spacing: t.space.m,
      runSpacing: t.space.xs,
      children: [
        for (final (color, label) in [
          (t.colors.textMuted, sound),
          (t.colors.success, result),
          (t.colors.warning, noise),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              AppCrisp(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
              ),
              AppLine(label, style: t.text.caption.copyWith(color: t.colors.textMuted)),
            ],
          ),
      ],
    );
  }
}
