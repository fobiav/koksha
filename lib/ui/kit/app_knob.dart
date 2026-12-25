import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_drag_select.dart';
import 'app_drag_shield.dart';
import 'middle.dart';

/// A round knob, as in sound plugins: dragging up or to the right makes the value bigger, Shift slows
/// it down, a double press restores the usual value.
class AppKnob extends StatefulWidget {
  const AppKnob({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.format,
    required this.onChanged,
    this.step = 1,
    this.ratio = false,
    this.onReset,
  });

  final String label;
  final double value;
  final double min;
  final double max;

  /// The value under the knob.
  final String Function(double value) format;

  /// `null`: the knob does not turn.
  final ValueChanged<double>? onChanged;
  final double step;

  /// Equal turns multiply the value instead of adding to it (time, frequency).
  final bool ratio;
  final VoidCallback? onReset;

  static const width = 78.0;

  @override
  State<AppKnob> createState() => _AppKnobState();
}

class _AppKnobState extends State<AppKnob> {
  /// Where the knob is while being turned, 0…1: finer than the step of the value.
  double? _turn;
  Duration? _lastDown;

  /// This many pixels from one end to the other.
  static const _travel = 180.0;

  double _toTurn(double v) {
    final (min, max) = (widget.min, widget.max);
    final t = widget.ratio ? log(v / min) / log(max / min) : (v - min) / (max - min);
    return t.clamp(0.0, 1.0);
  }

  double _toValue(double turn) {
    final (min, max) = (widget.min, widget.max);
    final v = widget.ratio ? min * pow(max / min, turn) : min + (max - min) * turn;
    return ((v / widget.step).round() * widget.step).clamp(min, max).toDouble();
  }

  void _set(double turn) {
    final before = _toValue(_turn ?? _toTurn(widget.value));
    setState(() => _turn = turn.clamp(0.0, 1.0));
    final now = _toValue(_turn!);
    if (now != before) widget.onChanged?.call(now);
  }

  void _down(PointerDownEvent e) {
    if (widget.onChanged == null || e.buttons & kPrimaryButton == 0) return;
    final again = _lastDown != null && e.timeStamp - _lastDown! < kDoubleTapTimeout;
    _lastDown = again ? null : e.timeStamp;
    if (again) widget.onReset?.call();
  }

  void _drag(DragUpdateDetails d) {
    // A drag is not the first half of a double press.
    _lastDown = null;
    final slow = HardwareKeyboard.instance.isShiftPressed ? 0.2 : 1.0;
    _set((_turn ?? _toTurn(widget.value)) + (d.delta.dx - d.delta.dy) / _travel * slow);
  }

  double _next(int steps) => (widget.value + widget.step * steps).clamp(widget.min, widget.max).toDouble();

  void _by(int steps) {
    final v = _next(steps);
    if (v != widget.value) widget.onChanged?.call(v);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final on = widget.onChanged != null;
    final text = widget.format(widget.value);
    return Semantics(
      label: widget.label,
      value: text,
      increasedValue: on ? widget.format(_next(1)) : null,
      decreasedValue: on ? widget.format(_next(-1)) : null,
      slider: true,
      enabled: on,
      onIncrease: on ? () => _by(1) : null,
      onDecrease: on ? () => _by(-1) : null,
      child: ExcludeSemantics(
        child: MetaData(
          metaData: AppDragZone.own,
          child: AppDragShield(
            cursor: on ? SystemMouseCursors.resizeUpDown : MouseCursor.defer,
            child: Listener(
              onPointerDown: _down,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: on ? _drag : null,
                onPanEnd: (_) => setState(() => _turn = null),
                onPanCancel: () => setState(() => _turn = null),
                child: SizedBox(
                  width: AppKnob.width,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppLine(
                        widget.label,
                        style: t.text.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      CustomPaint(
                        size: const Size.square(44),
                        painter: _KnobPainter(
                          turn: _turn ?? _toTurn(widget.value),
                          face: c.surfaceRaised,
                          track: c.borderStrong,
                          fill: on ? c.accent : c.textMuted,
                          mark: c.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AppLine(text, style: t.text.caption.copyWith(color: c.text), maxLines: 1),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KnobPainter extends CustomPainter {
  const _KnobPainter({
    required this.turn,
    required this.face,
    required this.track,
    required this.fill,
    required this.mark,
  });

  final double turn;
  final Color face;
  final Color track;
  final Color fill;
  final Color mark;

  /// From lower left to lower right over the top.
  static const _start = pi * 0.75;
  static const _sweep = pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 2;
    final ring = Rect.fromCircle(center: center, radius: radius);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;
    canvas
      ..drawArc(ring, _start, _sweep, false, line..color = track)
      ..drawArc(ring, _start, _sweep * turn, false, line..color = fill)
      ..drawCircle(center, radius - 5, Paint()..color = face);
    final to = Offset.fromDirection(_start + _sweep * turn);
    canvas.drawLine(
      center + to * (radius * 0.3),
      center + to * (radius - 7),
      line
        ..color = mark
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_KnobPainter old) =>
      old.turn != turn || old.face != face || old.track != track || old.fill != fill || old.mark != mark;
}
