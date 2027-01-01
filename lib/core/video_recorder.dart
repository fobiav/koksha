// Recording of video messages into a file. The core writes them (Windows only
// so far): the middle of the camera picture as a square, with the microphone.
// Fake in tests.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'calls/calls.dart';
import 'rust/bridge/api/record.dart' as bridge;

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

class CoreVideoRecorder implements VideoRecorder {
  String? _path;

  @override
  bool get supported => bridge.recordSupported();

  @override
  Future<void> start(CameraPreview camera, {required String microphone}) async {
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}${Platform.pathSeparator}$_prefix${DateTime.now().millisecondsSinceEpoch}.mp4';
    bridge.recordMessageStart(path: path, video: camera.trackId ?? '', microphone: microphone);
    _path = path;
  }

  @override
  Future<String> stop() async {
    final path = _path;
    _path = null;
    if (path == null || !await bridge.recordMessageStop()) throw StateError('no video message is being recorded');
    return path;
  }

  @override
  Future<void> cancel() async {
    final path = _path;
    _path = null;
    if (path == null) return;
    try {
      await bridge.recordMessageStop();
    } finally {
      await deleteVideoNote(path);
    }
  }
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

final videoRecorderProvider = Provider<VideoRecorder>((_) => CoreVideoRecorder());
