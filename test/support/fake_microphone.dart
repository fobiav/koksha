// A fake core microphone: calls are recorded in fields.

import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/ui/kit/kit.dart' show FrequencyView;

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

  @override
  double gainFor(double voice) => -20 - voice;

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
