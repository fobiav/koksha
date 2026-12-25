import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_drag_select.dart';

/// A slider in theme colours (volume and so on).
///
/// The thumb follows the mouse by itself, without waiting for the new value to
/// come back from above: applying it may take long (recounting the theme of the
/// whole window). Values go out no more often than [_step], the last one always
/// does.
class AppSlider extends StatefulWidget {
  const AppSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
    this.onReset,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;

  /// How many equal steps the value goes in. The thumb still moves smoothly:
  /// the stock slider starts a new animation at every step and falls behind the
  /// mouse.
  final int? divisions;

  /// A caption above the thumb while dragging.
  final String? label;

  /// A double click restores the usual value.
  final VoidCallback? onReset;

  @override
  State<AppSlider> createState() => _AppSliderState();
}

const _step = Duration(milliseconds: 50);

class _AppSliderState extends State<AppSlider> {
  /// Where the thumb is while being dragged.
  double? _drag;
  double? _unsent;
  double? _sent;
  Timer? _pause;

  double _snap(double v) => switch (widget.divisions) {
    final n? => widget.min + ((v - widget.min) / (widget.max - widget.min) * n).round() / n * (widget.max - widget.min),
    null => v,
  };

  void _move(double v) {
    setState(() => _drag = v);
    _send(_snap(v));
  }

  void _send(double v) {
    if (_pause != null) {
      _unsent = v;
      return;
    }
    if (v == _sent) return;
    widget.onChanged?.call(_sent = v);
    _pause = Timer(_step, () {
      _pause = null;
      final next = _unsent;
      _unsent = null;
      if (next != null) _send(next);
    });
  }

  Duration? _lastDown;
  bool _reset = false;

  void _down(PointerDownEvent e) {
    final prev = _lastDown;
    _lastDown = e.timeStamp;
    _reset = prev != null && e.timeStamp - prev < kDoubleTapTimeout;
  }

  void _end(double _) {
    if (_reset) {
      _reset = false;
      _lastDown = null;
      _pause?.cancel();
      _pause = null;
      _unsent = _sent = null;
      setState(() => _drag = null);
      widget.onReset?.call();
      return;
    }
    _pause?.cancel();
    _pause = null;
    final last = _unsent;
    _unsent = null;
    if (last != null && last != _sent) widget.onChanged?.call(last);
    _sent = null;
    setState(() => _drag = null);
  }

  @override
  void dispose() {
    _pause?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    // Inside a message the slider is dragged instead of selecting messages.
    return MetaData(
      metaData: AppDragZone.own,
      child: Listener(
        // A double-click gesture would delay every press, so it is counted
        // here.
        behavior: HitTestBehavior.translucent,
        onPointerDown: widget.onReset == null ? null : _down,
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            showValueIndicator: ShowValueIndicator.onDrag,
            trackHeight: 4,
            trackShape: const RoundedRectSliderTrackShape(),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8, elevation: 0, pressedElevation: 0),
            overlayShape: SliderComponentShape.noOverlay,
          ),
          child: SizedBox(
            height: t.sizes.small,
            child: Slider(
              // The track takes the whole width, the thumb never leaves it.
              padding: EdgeInsets.zero,
              value: (_drag ?? widget.value).clamp(widget.min, widget.max),
              min: widget.min,
              max: widget.max,
              label: widget.label,
              activeColor: c.accent,
              inactiveColor: c.borderStrong,
              thumbColor: t.brightness == Brightness.dark ? c.textStrong : c.accent,
              onChanged: widget.onChanged == null ? null : _move,
              onChangeEnd: _end,
            ),
          ),
        ),
      ),
    );
  }
}
