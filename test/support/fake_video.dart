import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:koksha/core/calls/calls.dart' show CameraPreview;
import 'package:koksha/core/media/video.dart';
import 'package:koksha/core/video_recorder.dart';

/// Opens every path as a silent 4×2 clip, a frame in 100 ms.
class FakeVideo implements VideoBackend {
  FakeVideo({this.length = 10});

  /// Frames.
  final int length;
  late FakeFrames last;
  final opened = <String>[];

  /// Any clip, not only video messages.
  @override
  bool supported = true;
  @override
  bool get notes => true;

  @override
  Future<FrameSource?> frames(String path, Size limit) async {
    opened.add(path);
    return last = FakeFrames(length);
  }

  @override
  Future<SoundTrack?> sound(String path) async => null;
  @override
  Future<void> nextTick() => Future.delayed(const Duration(milliseconds: 5));
}

class FakeFrames implements FrameSource {
  FakeFrames(this.length);

  final int length;
  var _at = 0;
  bool closed = false;
  final sought = <int>[];

  @override
  int get width => 4;
  @override
  int get height => 2;
  @override
  int get durationMs => length * 100;

  @override
  Future<RawFrame?> next(int fromMs) async {
    while (_at * 100 < fromMs) {
      _at++;
    }
    if (_at >= length) return null;
    return (width: 4, height: 2, ts: _at++ * 100, bgra: Uint8List(32));
  }

  @override
  Future<void> seek(int ms) async {
    sought.add(ms);
    _at = ms ~/ 100;
  }

  @override
  void close() => closed = true;
}

/// Records nothing and remembers what was asked.
class FakeVideoRecorder implements VideoRecorder {
  final log = <String>[];
  Object? error;

  @override
  bool supported = true;

  @override
  Future<void> start(CameraPreview camera, {required String microphone}) async {
    if (error case final e?) throw e;
    log.add('start');
  }

  @override
  Future<String> stop() async {
    log.add('stop');
    return '/nowhere/video_message_1.mp4';
  }

  @override
  Future<void> cancel() async => log.add('cancel');
}
