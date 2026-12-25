// Where others hear my voice from: an extension turns the knobs, the sound
// itself never leaves the core.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@immutable
class VoicePlace {
  const VoicePlace({this.pan = 0, this.distance = 0});

  /// -1 is the left ear, 1 is the right one.
  final double pan;

  /// 0 is right by the listener, 1 is far away.
  final double distance;

  static VoicePlace? parse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    double number(Object? v, double min) => v is num && v.isFinite ? v.toDouble().clamp(min, 1.0) : 0;
    return VoicePlace(pan: number(json['pan'], -1), distance: number(json['distance'], 0));
  }

  @override
  bool operator ==(Object other) => other is VoicePlace && other.pan == pan && other.distance == distance;

  @override
  int get hashCode => Object.hash(pan, distance);
}

/// The place set last by a running extension; `null`: the voice goes as is.
class VoicePlaces extends Notifier<VoicePlace?> {
  final _all = <String, VoicePlace>{};

  @override
  VoicePlace? build() => null;

  void set(String extension, VoicePlace? place) {
    _all.remove(extension);
    if (place != null) _all[extension] = place;
    state = _all.values.lastOrNull;
  }

  void keep(Set<String> running) {
    _all.removeWhere((id, _) => !running.contains(id));
    state = _all.values.lastOrNull;
  }
}

final voicePlaceProvider = NotifierProvider<VoicePlaces, VoicePlace?>(VoicePlaces.new);
