import 'dart:math';
import 'dart:typed_data';

import 'package:koksha/core/speech.dart';
import 'package:koksha/core/voice_recorder.dart';

/// Records nothing and remembers what was asked.
class FakeVoiceRecorder implements VoiceRecorder {
  final log = <String>[];

  /// What a recording leaves behind.
  String? file;
  bool granted = true;
  List<double> loud = [0.5];

  @override
  Future<bool> allowed() async => granted;

  @override
  Future<bool> start({String? microphone}) async {
    log.add('start');
    return granted;
  }

  @override
  Stream<double> levels() => Stream.fromIterable(loud);

  @override
  Future<String?> stop() async {
    log.add('stop');
    return file;
  }

  @override
  Future<void> cancel() async => log.add('cancel');
}

/// Says [said] about every message.
class FakeSpeech implements SpeechCore {
  String said = 'See you at seven';
  bool here = false;
  List<SpeechDownload> downloads = const [
    SpeechDownload(done: 20 * 1024 * 1024, ready: false),
    SpeechDownload(done: 0, ready: true),
  ];
  final log = <String>[];

  @override
  int get size => 40 * 1024 * 1024;

  @override
  bool ready(String dir) => here;

  @override
  Stream<SpeechDownload> download(String dir) async* {
    log.add('download');
    for (final d in downloads) {
      here = here || d.ready;
      yield d;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  @override
  Future<void> remove(String dir) async {
    log.add('remove');
    here = false;
  }

  @override
  Future<String> text(String path, String dir, String language) async {
    log.add('text $language');
    return said;
  }

  @override
  Future<VoiceWave> wave(String path, int bars) async => VoiceWave(
    levels: Float64List.fromList([for (var i = 0; i < bars; i++) (sin(i / 2) * sin(i / 9)).abs()]),
    millis: 14000,
  );
}
