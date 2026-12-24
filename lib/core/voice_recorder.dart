// Recording of voice messages into a file; the only place where the app talks
// to the `record` package. Fake in tests.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

abstract interface class VoiceRecorder {
  /// Starts; `false`: the microphone is not allowed.
  Future<bool> start();

  /// Ends; the recorded file or `null` if there is nothing.
  Future<String?> stop();

  /// Ends and deletes what was recorded.
  Future<void> cancel();
}

/// Start of the file name by which a voice message is recognised.
const _prefix = 'voice_';

bool isVoiceName(String name) => name.startsWith(_prefix) && name.endsWith('.m4a');

class PlatformVoiceRecorder implements VoiceRecorder {
  final _recorder = AudioRecorder();

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}${Platform.pathSeparator}$_prefix${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(bitRate: 48000, numChannels: 1, sampleRate: 48000, noiseSuppress: true, autoGain: true),
      path: path,
    );
    return true;
  }

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> cancel() => _recorder.cancel();

  Future<void> dispose() => _recorder.dispose();
}

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final r = PlatformVoiceRecorder();
  ref.onDispose(r.dispose);
  return r;
});
