// The sound of a stream begins softly. In the first moments a track gives noise: frames that came
// before the decryption was attached to it, and the sound itself cut in the middle.

import 'dart:async';

import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;

class SoftStart {
  /// The decryption is attached by several requests to the plugin, and what came before it still
  /// waits to be played.
  static const silence = Duration(milliseconds: 300);
  static const step = Duration(milliseconds: 25);
  static const _steps = 8;

  /// Tracks that have begun: a repeated news about one does not make it quiet again. Not by the id:
  /// a new connection to the same person has a track with the same one.
  final _begun = Expando<bool>();
  final _volumes = Map<rtc.MediaStreamTrack, double>.identity();
  final _timers = <Timer>{};

  /// What part of its volume a track has now.
  double of(rtc.MediaStreamTrack track) => _volumes[track] ?? 1;

  /// [changed] is called after every change of [of]; the first one is on the caller.
  void begin(rtc.MediaStreamTrack track, void Function() changed) {
    if (_begun[track] ?? false) return;
    _begun[track] = true;
    _volumes[track] = 0;
    _after(silence, () => _rise(track, 1, changed));
  }

  void _rise(rtc.MediaStreamTrack track, int n, void Function() changed) {
    if (n < _steps) {
      // By squares: to the ear it is even.
      _volumes[track] = (n / _steps) * (n / _steps);
      _after(step, () => _rise(track, n + 1, changed));
    } else {
      _volumes.remove(track);
    }
    changed();
  }

  void _after(Duration time, void Function() then) {
    late final Timer timer;
    timer = Timer(time, () {
      _timers.remove(timer);
      then();
    });
    _timers.add(timer);
  }

  void stop() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _volumes.clear();
  }
}
