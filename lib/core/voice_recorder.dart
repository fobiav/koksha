// Recording of voice messages into a file; the only place where the app talks
// to the `record` package. Fake in tests.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

abstract interface class VoiceRecorder {
  /// Whether the microphone is allowed; a phone asks the person the first time.
  Future<bool> allowed();

  /// Starts; `false`: the microphone is not allowed. [microphone] is the name of
  /// a device; without it, or if it is not connected, the usual one is used.
  Future<bool> start({String? microphone});

  /// How loud it is now (0…1), ten times a second while it records.
  Stream<double> levels();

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
  Future<bool> allowed() => _recorder.hasPermission();

  @override
  Future<bool> start({String? microphone}) async {
    if (!await allowed()) return false;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}${Platform.pathSeparator}$_prefix${DateTime.now().millisecondsSinceEpoch}.m4a';
    final device = microphone == null
        ? null
        : (await _recorder.listInputDevices()).where((d) => d.label == microphone).firstOrNull;
    await _recorder.start(
      RecordConfig(
        bitRate: 48000,
        numChannels: 1,
        sampleRate: 48000,
        noiseSuppress: true,
        autoGain: true,
        device: device,
      ),
      path: path,
    );
    return true;
  }

  /// Quieter than this is silence, dB.
  static const _silence = -50.0;

  @override
  Stream<double> levels() => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 100))
      .map((a) => (1 - a.current / _silence).clamp(0.0, 1.0));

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
