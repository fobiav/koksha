import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Where things fly ([AppFlight]): their places are counted from its corner, so the area itself may
/// move and change its size.
class AppFlightArea extends SingleChildRenderObjectWidget {
  const AppFlightArea({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFlightArea();
}

class _RenderFlightArea extends RenderProxyBox {}

/// How the things below are arranged. Any value: when it changes, they fly to their new places; when
/// only their sizes change, they follow at once.
class AppArrangement extends InheritedWidget {
  const AppArrangement({super.key, required this.value, required super.child});

  /// `null`: nothing flies here (a thing held by the mouse).
  final Object? value;

  @override
  bool updateShouldNotify(AppArrangement oldWidget) => value != oldWidget.value;
}

/// Flies to its place when the arrangement changes ([AppArrangement]). With a `GlobalKey` also from
/// one part of the area to another.
class AppFlight extends StatefulWidget {
  const AppFlight({super.key, required this.child});

  final Widget child;

  @override
  State<AppFlight> createState() => _AppFlightState();
}

class _AppFlightState extends State<AppFlight> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: 200), value: 1);
  late final _curve = CurvedAnimation(parent: _time, curve: Curves.easeOut);

  @override
  void dispose() {
    _curve.dispose();
    _time.dispose();
    super.dispose();
  }

  /// Called while painting: the clock starts after it.
  void _start() => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (mounted) unawaited(_time.forward(from: 0));
  });

  @override
  Widget build(BuildContext context) => _Flight(
    time: _curve,
    arrangement: context.dependOnInheritedWidgetOfExactType<AppArrangement>()?.value,
    still: MediaQuery.disableAnimationsOf(context),
    onStart: _start,
    child: widget.child,
  );
}

class _Flight extends SingleChildRenderObjectWidget {
  const _Flight({
    required this.time,
    required this.arrangement,
    required this.still,
    required this.onStart,
    super.child,
  });

  final Animation<double> time;
  final Object? arrangement;
  final bool still;
  final VoidCallback onStart;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFlight(time, onStart, arrangement, still: still);

  @override
  void updateRenderObject(BuildContext context, _RenderFlight renderObject) => renderObject
    ..still = still
    ..arrangement = arrangement;
}

/// Only the picture flies: the layout is at its end at once, so what is under the mouse is counted
/// from places that stand still.
class _RenderFlight extends RenderProxyBox {
  _RenderFlight(this._time, this._onStart, this._arrangement, {required this.still});

  final Animation<double> _time;
  final VoidCallback _onStart;
  bool still;

  Object? _arrangement;
  set arrangement(Object? value) {
    if (value == _arrangement) return;
    _arrangement = value;
    _changed = value != null;
    markNeedsPaint();
  }

  bool _changed = false;

  /// Where it was drawn the last time and where it started from.
  Rect? _shown, _from;

  /// The clock has not been started yet.
  bool _starting = false;

  void _tick() {
    _starting = false;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _time.addListener(_tick);
  }

  @override
  void detach() {
    _time.removeListener(_tick);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    RenderObject? area = parent;
    while (area != null && area is! _RenderFlightArea) {
      area = area.parent;
    }
    final place = MatrixUtils.transformRect(getTransformTo(area), Offset.zero & size);
    if (_changed) {
      _changed = false;
      if (_shown case final before? when !still && before != place) {
        _from = before;
        _starting = true;
        _onStart();
      }
    }
    final done = _starting ? 0.0 : _time.value;
    final from = _from;
    if (from == null || done == 1 || place.isEmpty) {
      _from = null;
      _shown = place;
      return super.paint(context, offset);
    }
    final now = _shown = Rect.lerp(from, place, done)!;
    context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.translationValues(now.left - place.left, now.top - place.top, 0)
        ..scaleByDouble(now.width / place.width, now.height / place.height, 1, 1),
      super.paint,
    );
  }
}
