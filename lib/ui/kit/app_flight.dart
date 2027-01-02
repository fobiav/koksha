import 'dart:async';
import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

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
  const AppArrangement({super.key, required this.value, this.speed, this.lifted = false, required super.child});

  final Object? value;

  /// What they fly off with, pixels a second: let go by a hand. `null`: as they flew before.
  final Offset? speed;

  /// In the hand: a little larger, with a shadow.
  final bool lifted;

  @override
  bool updateShouldNotify(AppArrangement oldWidget) => value != oldWidget.value || lifted != oldWidget.lifted;
}

/// Flies to its place when the arrangement changes ([AppArrangement]), like on a spring: a new place
/// on the way turns it without a stop or a jerk. With a `GlobalKey` also from one part of the area to
/// another.
class AppFlight extends StatefulWidget {
  const AppFlight({super.key, required this.child});

  final Widget child;

  /// Where the one with this key is seen now, on its way too, in global coordinates.
  static Rect? seen(Key? key) => switch (key) {
    GlobalKey() => switch (key.currentContext?.findRenderObject()) {
      final _RenderFlight flight => flight.seen,
      _ => null,
    },
    _ => null,
  };

  @override
  State<AppFlight> createState() => _AppFlightState();
}

class _AppFlightState extends State<AppFlight> with SingleTickerProviderStateMixin {
  late final _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  void _tick(Duration now) {
    final seconds = (now - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = now;
    final flight = context.findRenderObject()! as _RenderFlight;
    if (!flight.advance(seconds)) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Called while painting: the clock starts after it.
  void _start() => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _ticker.isActive) return;
    _last = Duration.zero;
    unawaited(_ticker.start());
  });

  @override
  Widget build(BuildContext context) {
    final arrangement = context.dependOnInheritedWidgetOfExactType<AppArrangement>();
    return _Flight(
      arrangement: arrangement?.value,
      speed: arrangement?.speed,
      still: MediaQuery.disableAnimationsOf(context),
      onStart: _start,
      child: _Lifted(up: arrangement?.lifted ?? false, child: widget.child),
    );
  }
}

class _Lifted extends StatelessWidget {
  const _Lifted({required this.up, required this.child});

  final bool up;
  final Widget child;

  static const _time = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final time = MediaQuery.disableAnimationsOf(context) ? Duration.zero : _time;
    return AnimatedScale(
      scale: up ? 1.03 : 1,
      duration: time,
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: time,
        curve: Curves.easeOut,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(t.radii.l), boxShadow: up ? t.shadow : const []),
        child: child,
      ),
    );
  }
}

class _Flight extends SingleChildRenderObjectWidget {
  const _Flight({
    required this.arrangement,
    required this.speed,
    required this.still,
    required this.onStart,
    super.child,
  });

  final Object? arrangement;
  final Offset? speed;
  final bool still;
  final VoidCallback onStart;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFlight(onStart, arrangement, still: still);

  @override
  void updateRenderObject(BuildContext context, _RenderFlight renderObject) => renderObject
    ..still = still
    ..arrange(arrangement, speed);
}

/// One side of what is left to fly, and how fast it goes.
class _Spring {
  double left = 0, speed = 0;

  /// The higher, the sooner it is there: about a quarter of a second.
  static const _stiffness = 24.0;

  /// Comes to zero without swinging over it.
  void advance(double seconds) {
    final push = (speed + _stiffness * left) * seconds;
    final fade = exp(-_stiffness * seconds);
    speed = (speed - _stiffness * push) * fade;
    left = (left + push) * fade;
  }

  bool get there => left.abs() < 0.1 && speed.abs() < 4;
}

/// Only the picture flies: the layout is at its end at once, so what is under the mouse is counted
/// from places that stand still.
class _RenderFlight extends RenderProxyBox {
  _RenderFlight(this._onStart, this._arrangement, {required this.still});

  final VoidCallback _onStart;
  bool still;

  Object? _arrangement;
  void arrange(Object? value, Offset? speed) {
    if (value == _arrangement) return;
    _arrangement = value;
    _changed = true;
    if (speed != null) {
      _x.speed = speed.dx;
      _y.speed = speed.dy;
    }
    markNeedsPaint();
  }

  bool _changed = false;

  /// From the place to where it is seen.
  final _x = _Spring(), _y = _Spring(), _width = _Spring(), _height = _Spring();
  late final _springs = [_x, _y, _width, _height];

  /// Where it was drawn the last time.
  Rect? _shown;

  RenderObject? get _area {
    RenderObject? area = parent;
    while (area != null && area is! _RenderFlightArea) {
      area = area.parent;
    }
    return area;
  }

  Rect? get seen => switch (_shown) {
    final shown? when attached => MatrixUtils.transformRect(_area!.getTransformTo(null), shown),
    _ => null,
  };

  void _land() {
    for (final s in _springs) {
      s
        ..left = 0
        ..speed = 0;
    }
  }

  /// Whether there is still a way to go.
  bool advance(double seconds) {
    for (final s in _springs) {
      s.advance(seconds);
    }
    markNeedsPaint();
    if (!_springs.every((s) => s.there)) return true;
    _land();
    return false;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final place = MatrixUtils.transformRect(getTransformTo(_area), Offset.zero & size);
    if (_changed) {
      _changed = false;
      if (_shown case final before? when !still) {
        _x.left = before.left - place.left;
        _y.left = before.top - place.top;
        _width.left = before.width - place.width;
        _height.left = before.height - place.height;
        if (!_springs.every((s) => s.there)) _onStart();
      } else {
        _land();
      }
    }
    if (place.isEmpty || _springs.every((s) => s.left == 0)) {
      _shown = place;
      return super.paint(context, offset);
    }
    final now = _shown = Rect.fromLTWH(
      place.left + _x.left,
      place.top + _y.left,
      max(0, place.width + _width.left),
      max(0, place.height + _height.left),
    );
    // What is around may be scaled: the way is measured in the area, drawn here.
    context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.translationValues(_x.left * size.width / place.width, _y.left * size.height / place.height, 0)
        ..scaleByDouble(now.width / place.width, now.height / place.height, 1, 1),
      super.paint,
    );
  }
}
