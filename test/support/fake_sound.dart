import 'dart:async';

import 'package:koksha/core/media/sound_track.dart';

/// Plays nothing: a test says what has been heard.
class FakeTrack implements SoundTrack {
  FakeTrack(this.path);

  final String path;
  final log = <String>[];
  final _positions = StreamController<Duration>.broadcast(sync: true);
  final _ends = StreamController<void>.broadcast(sync: true);

  void heard(Duration d) => _positions.add(d);
  void end() => _ends.add(null);

  @override
  Stream<Duration> get positions => _positions.stream;
  @override
  Stream<Duration> get durations => Stream.value(const Duration(seconds: 20));
  @override
  Stream<void> get ends => _ends.stream;
  @override
  Future<void> play() async => log.add('play');
  @override
  Future<void> pause() async => log.add('pause');
  @override
  Future<void> seek(Duration to) async => log.add('seek ${to.inSeconds}');
  @override
  Future<void> setVolume(double v) async => log.add('volume $v');
  @override
  Future<void> setSpeed(double v) async => log.add('speed $v');
  @override
  Future<void> close() async => log.add('close');
}

/// All tracks that were opened, the last one plays.
class FakeTracks {
  final all = <FakeTrack>[];
  FakeTrack get now => all.last;

  Future<SoundTrack> open(String path) async {
    all.add(FakeTrack(path));
    return now;
  }
}
