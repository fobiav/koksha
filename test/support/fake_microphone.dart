// A fake core microphone: calls are recorded in fields.

import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/ui/kit/kit.dart' show EqPoint, FrequencyView;

class FakeMicrophone implements Microphone {
  MicEffects? effects;
  double learned = 0;
  final holds = <bool>[];
  int attached = 0;

  @override
  Future<void> prepare() async {}

  final started = <(String, String)>[];
  int stopped = 0;
  bool listening = false;
  double level = -35;

  @override
  bool supported = true;

  @override
  void setEffects(MicEffects e) => effects = e;

  /// The new processing; `null` in Legacy.
  NewVoice? voice;
  VoiceState state = VoiceState.fine;
  List<double> memory = const [];

  @override
  void setVoice(NewVoice? v) => voice = v;

  @override
  VoiceState voiceState() => state;

  @override
  String? voiceProblem() => state == VoiceState.broken ? 'no library' : null;

  @override
  List<double> voiceMemory() => memory;

  @override
  void setVoiceMemory(List<double> m) => memory = m;

  @override
  double autoGain() => learned;

  @override
  void setAutoGain(double db) => learned = db;

  @override
  void holdVolume(bool on) => holds.add(on);

  @override
  bool attach() {
    attached++;
    return true;
  }

  @override
  Future<void> testStart({required String microphone, required String speaker}) async =>
      started.add((microphone, speaker));

  @override
  void testListen(bool on) => listening = on;

  List<double> noise = const [];

  /// What the next measurements of the voice give.
  final voices = <double?>[];

  @override
  Future<double?> measureVoice(Duration time) async => voices.removeAt(0);

  /// Files the sample was written to and whether it was continued.
  final kept = <(String, bool)>[];
  List<EqPoint> tone = const [];
  String? playing;

  @override
  Future<void> sampleKeep(String path, {required bool more}) async => kept.add((path, more));

  @override
  Future<List<EqPoint>> voiceTone() async => tone;

  @override
  Future<void> samplePlay(String path, {required String speaker}) async => playing = path;

  @override
  void sampleStop() => playing = null;

  @override
  double? samplePosition() => playing == null ? null : 0.5;

  VoiceMeters meters = const VoiceMeters();

  @override
  VoiceMeters testMeters() => meters;

  @override
  List<double> compressorCurve(CompressorValues values, List<double> levels) => [
    for (final v in levels)
      (v <= values.threshold ? v : values.threshold + (v - values.threshold) / values.ratio) + values.makeup,
  ];

  @override
  Duration delay(MicEffects e) => Duration(milliseconds: e.clicks ? 45 : 5);

  @override
  double gainFor(double voice) => -23.5 - voice;

  @override
  Future<List<double>> learnNoise() async => noise;

  @override
  double testLevel() => level;

  FrequencyView spectrum = const FrequencyView();

  @override
  FrequencyView testSpectrum() => spectrum;

  @override
  List<double> response() => List.filled(spectrum.sound.length, 0);

  @override
  Future<void> testStop() async => stopped++;
}
