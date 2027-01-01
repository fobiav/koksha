// A sound file that can be wound; the only place that plays recordings with
// `audioplayers` (sounds of the app itself are in `core/sound`). Fake in tests.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class SoundTrack {
  Stream<Duration> get positions;
  Stream<Duration> get durations;

  /// Played to the end.
  Stream<void> get ends;
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration to);
  Future<void> setVolume(double v);

  /// One is the usual speed.
  Future<void> setSpeed(double v);
  Future<void> close();
}

/// Opens a file; the system tells the format by its extension.
Future<SoundTrack> openSoundTrack(String path) async {
  final p = AudioPlayer();
  final track = _PlayerTrack(p);
  try {
    // By default the file is let go at the end, and it could not be played
    // again.
    await p.setReleaseMode(ReleaseMode.stop);
    await p.setSourceDeviceFile(path);
    return track;
  } catch (_) {
    await track.close();
    rethrow;
  }
}

final soundTrackProvider = Provider<Future<SoundTrack> Function(String path)>((ref) => openSoundTrack);

class _PlayerTrack implements SoundTrack {
  _PlayerTrack(this._p) {
    _listening = _p.onDurationChanged.listen((d) {
      _duration = d;
      _durations.add(d);
    });
  }

  final AudioPlayer _p;
  final _durations = StreamController<Duration>.broadcast();
  late final StreamSubscription<Duration> _listening;
  Duration? _duration;
  double _speed = 1;
  bool _playing = false;

  @override
  Stream<Duration> get positions => _p.onPositionChanged;

  /// The duration is told while the file opens, before anybody listens.
  @override
  Stream<Duration> get durations async* {
    if (_duration case final d?) yield d;
    yield* _durations.stream;
  }

  @override
  Stream<void> get ends => _p.onPlayerComplete.map((_) => _playing = false);

  @override
  Future<void> play() async {
    _playing = true;
    await _p.resume();
    if (_speed != 1) await _p.setPlaybackRate(_speed);
  }

  @override
  Future<void> pause() {
    _playing = false;
    return _p.pause();
  }

  @override
  Future<void> seek(Duration to) => _p.seek(to);
  @override
  Future<void> setVolume(double v) => _p.setVolume(v);

  /// Android starts a silent player when it is told the speed, so a paused one
  /// learns it with the next start.
  @override
  Future<void> setSpeed(double v) async {
    final changed = v != _speed;
    _speed = v;
    if (changed && _playing) await _p.setPlaybackRate(v);
  }

  @override
  Future<void> close() async {
    await _listening.cancel();
    await _durations.close();
    await _p.dispose();
  }
}
