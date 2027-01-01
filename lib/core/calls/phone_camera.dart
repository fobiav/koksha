// The cameras of a phone in a call: lenses as one zoom, front and back
// (android/.../PhoneCamera.kt). The track goes on, only the camera behind it
// changes.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_active.dart';
import '../log.dart';
import '../platform.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'calls.dart';

class PhoneCameraState {
  const PhoneCameraState({
    required this.front,
    required this.zoom,
    required this.min,
    required this.max,
    required this.stops,
    required this.canFlip,
  });

  PhoneCameraState.of(Map<Object?, Object?> m)
    : front = m['front']! as bool,
      zoom = m['zoom']! as double,
      min = m['min']! as double,
      max = m['max']! as double,
      stops = (m['stops']! as List<Object?>).cast<double>(),
      canFlip = m['canFlip']! as bool;

  final bool front;

  /// 1 is the main lens.
  final double zoom;
  final double min;
  final double max;

  /// Where the phone has a lens.
  final List<double> stops;
  final bool canFlip;

  PhoneCameraState at(double z) =>
      PhoneCameraState(front: front, zoom: z, min: min, max: max, stops: stops, canFlip: canFlip);

  @override
  bool operator ==(Object other) =>
      other is PhoneCameraState &&
      other.front == front &&
      other.zoom == zoom &&
      other.min == min &&
      other.max == max &&
      listEquals(other.stops, stops) &&
      other.canFlip == canFlip;

  @override
  int get hashCode => Object.hash(front, zoom, min, max, canFlip);
}

/// `null`: not a phone, the camera is off, or the phone gives no control of it.
class PhoneCamera extends Notifier<PhoneCameraState?> {
  static const _channel = MethodChannel('koksha/camera');

  /// Asks the phone about the camera behind [track]; `null`: it gives no control
  /// of it.
  static Future<PhoneCameraState?> ask(String method, String track, [Map<String, Object> more = const {}]) async {
    try {
      final now = await _channel.invokeMapMethod<Object?, Object?>(method, {'track': track, ...more});
      return now == null ? null : PhoneCameraState.of(now);
    } on PlatformException catch (e) {
      appLog.error('Phone camera, $method', e);
    } on MissingPluginException {
      // An interface test.
    }
    return null;
  }

  String? _track;

  /// Asked for while the previous request was on its way.
  double? _next;
  bool _busy = false;

  @override
  PhoneCameraState? build() {
    if (!isAndroid) return null;
    final call = ref.watch(activeCallProvider.notifier);
    _track = ref.watch(activeCallProvider.select((c) => c?.cameraOn == true ? call.engine?.cameraTrack : null));
    // Back in the app: the system may have taken the camera away meanwhile, and
    // a camera opened again begins without the zoom.
    ref.listen(appActiveProvider, (_, on) async {
      if (!on || _track == null) return;
      await Future<void>.delayed(const Duration(seconds: 1));
      if (ref.mounted && state != null) await zoom(state!.zoom);
    });
    if (_track case final track?) {
      unawaited(Future.microtask(() => _ask('state', track)));
    }
    return null;
  }

  Future<void> _ask(String method, String track, [Map<String, Object> more = const {}]) async {
    final next = await ask(method, track, more);
    if (!ref.mounted || track != _track || next == null) return;
    if (next.front != state?.front) {
      final mirror = ref.read(settingsProvider.notifier).valueOf(cameraMirrorSetting);
      // Seen like in a mirror only by the front camera.
      ref.read(activeCallProvider.notifier).engine?.setMirror(mirror && next.front);
    }
    // A zoom asked for later is already on the screen.
    state = _next == null ? next : next.at(state?.zoom ?? next.zoom);
  }

  Future<void> zoom(double value) async {
    final track = _track;
    final now = state;
    if (track == null || now == null) return;
    state = now.at(value.clamp(now.min, now.max));
    _next = state!.zoom;
    if (_busy) return;
    _busy = true;
    try {
      while (_next != null && track == _track) {
        final z = _next!;
        _next = null;
        await _ask('zoom', track, {'zoom': z});
      }
    } finally {
      _busy = false;
      _next = null;
    }
  }

  Future<void> flip() async {
    if (_track case final track?) await _ask('flip', track);
  }
}

final phoneCameraProvider = NotifierProvider<PhoneCamera, PhoneCameraState?>(PhoneCamera.new);

/// The stop whose lens is on at [zoom].
double? stopAt(List<double> stops, double zoom) =>
    stops.where((s) => s <= zoom + 0.01).fold<double?>(null, (best, s) => best == null ? s : math.max(best, s));
