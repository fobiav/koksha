// Recording of video messages into a file: the middle of the camera picture as a
// square, with the microphone. The core writes them on Windows, the system on
// Android (android/.../PhoneRecorder.kt). Fake in tests.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'calls/calls.dart';
import 'platform.dart';
import 'rust/bridge/api/record.dart' as bridge;
import 'voice_recorder.dart';

/// Start of the file name by which a video message is recognised.
const _prefix = 'video_message_';

bool isVideoNoteName(String name) => name.startsWith(_prefix) && name.endsWith('.mp4');

/// A video message is not longer than this.
const videoNoteLimit = Duration(minutes: 1);

abstract interface class VideoRecorder {
  bool get supported;

  /// Records what [camera] shows; [microphone] is the id of a device, empty
  /// means the usual one.
  Future<void> start(CameraPreview camera, {required String microphone});

  /// Ends; the recorded file.
  Future<String> stop();

  /// Ends and deletes what was recorded.
  Future<void> cancel();
}

/// What the systems have in common: the file.
abstract class _FileRecorder implements VideoRecorder {
  String? _path;

  Future<void> begin(String path, String track, String microphone);

  /// Finishes the file.
  Future<void> end();

  @override
  Future<void> start(CameraPreview camera, {required String microphone}) async {
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}${Platform.pathSeparator}$_prefix${DateTime.now().millisecondsSinceEpoch}.mp4';
    await begin(path, camera.trackId ?? '', microphone);
    _path = path;
  }

  @override
  Future<String> stop() async {
    final path = _path;
    _path = null;
    if (path == null) throw StateError('no video message is being recorded');
    await end();
    return path;
  }

  @override
  Future<void> cancel() async {
    final path = _path;
    _path = null;
    if (path == null) return;
    try {
      await end();
    } finally {
      await deleteVideoNote(path);
    }
  }
}

class CoreVideoRecorder extends _FileRecorder {
  @override
  bool get supported => bridge.recordSupported();

  @override
  Future<void> begin(String path, String track, String microphone) async =>
      bridge.recordMessageStart(path: path, video: track, microphone: microphone);

  @override
  Future<void> end() async {
    if (!await bridge.recordMessageStop()) throw StateError('the recording was lost');
  }
}

/// The phone chooses the microphone itself.
class PhoneVideoRecorder extends _FileRecorder {
  PhoneVideoRecorder(this._voice);

  static const _channel = MethodChannel('koksha/record');

  final VoiceRecorder _voice;

  @override
  bool get supported => true;

  @override
  Future<void> begin(String path, String track, String microphone) async {
    if (!await _voice.allowed()) throw StateError('the microphone is not allowed');
    await _channel.invokeMethod<void>('start', {'path': path, 'track': track});
  }

  @override
  Future<void> end() => _channel.invokeMethod<void>('stop');
}

/// A recording that is not sent leaves nothing on the disk.
Future<void> deleteVideoNote(String path) async {
  // The sound of a watched clip lies beside it.
  for (final f in [File(path), File('$path.sound.m4a')]) {
    try {
      if (f.existsSync()) await f.delete();
    } on FileSystemException {
      // Still open somewhere: the system cleans its temporary folder itself.
    }
  }
}

final videoRecorderProvider = Provider<VideoRecorder>(
  (ref) => isAndroid ? PhoneVideoRecorder(ref.watch(voiceRecorderProvider)) : CoreVideoRecorder(),
);
