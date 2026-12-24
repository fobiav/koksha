// Filters, sensitivity threshold, gain and microphone test ("Hear myself"). The core
// processes the sound (`rust/src/mic`), only on Windows so far.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show EqPoint, FrequencyView;
import '../platform.dart';
import '../rust/bridge/api/mic.dart' as bridge;
import '../settings/setting.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'mic_calibration.dart' show MicVoice, micVoicesProvider;

/// What to do with the microphone sound.
class MicEffects {
  const MicEffects({
    this.noise,
    this.clicks = false,
    this.gateDb,
    this.gainDb = 0,
    this.lowCut,
    this.eq = const [],
    this.autoGain = false,
    this.whisper,
    this.normal,
    this.shout,
    this.compress,
    this.deess,
    this.limiter,
  });

  /// The recorded noise to remove and by how much, dB.
  final ({List<double> sample, double reduce})? noise;

  /// Remove clicks of the mouse and the keyboard.
  final bool clicks;

  /// Threshold, dB; `null` means the microphone is always open.
  final double? gateDb;
  final double gainDb;

  /// Low cut: from which frequency and how sharply (dB per octave).
  final ({double hz, int slope})? lowCut;

  /// Equalizer points.
  final List<EqPoint> eq;
  final bool autoGain;

  /// Volume of the whisper, of the usual voice and of the shout, dB: what the
  /// automatic gain and the compressor go by (see `MicVoices`).
  final double? whisper;
  final double? normal;
  final double? shout;

  /// How strongly to compress the volume, 1…10; `null` means no compression.
  final double? compress;

  /// How much softer "s" and "sh" get, 1…10; `null` means not at all.
  final double? deess;

  /// Never louder than `ceiling`, dB; recovers in about `release` ms.
  final ({double ceiling, double release})? limiter;
}

/// The microphone in the core (a fake in tests).
abstract interface class Microphone {
  bool get supported;

  /// Takes effect at once, in a call and in the test.
  void setEffects(MicEffects effects);

  /// What the automatic gain settled on, dB; remembered for every microphone.
  double autoGain();
  void setAutoGain(double db);

  /// The gain a voice of this volume needs, dB.
  double gainFor(double voice);

  /// Do not let the system and other programs move the microphone volume.
  void holdVolume(bool on);

  /// Make sure that calls can open the sound cards of this computer (before
  /// connecting).
  Future<void> prepare();

  /// Attach processing to the call microphone (after connecting to it).
  bool attach();

  Future<void> testStart({required String microphone, required String speaker});
  void testListen(bool on);

  /// Record the noise of the running test for about 4 seconds; empty if nothing
  /// is heard.
  Future<List<double>> learnNoise();

  /// Volume of the voice in the running test over [time], dB; `null` if nobody
  /// spoke.
  Future<double?> measureVoice(Duration time);

  /// Keep the voice [measureVoice] has just heard as the sample in this file;
  /// [more]: after what is already there.
  Future<void> sampleKeep(String path, {required bool more});

  /// The equalizer that suits the voice [measureVoice] has just heard.
  Future<List<EqPoint>> voiceTone();

  /// Play the sample over and over, processed as [preview] says.
  Future<void> samplePlay(String path, {required String speaker});
  void sampleStop();

  /// Which part of the sample has been played, 0…1; `null` when it is silent.
  double? samplePosition();

  /// Let the sample be heard with other effects; `null`: with those of the
  /// microphone.
  void preview(MicEffects? effects);

  /// How much later the voice is heard because of these effects.
  Duration delay(MicEffects effects);

  /// Volume since the last call, dB (0 is the maximum).
  double testLevel();

  /// The sound of the test by frequency, right now, without the curve.
  FrequencyView testSpectrum();

  /// How the low cut and the equalizer change every frequency, dB.
  List<double> response();
  Future<void> testStop();
}

class RustMicrophone implements Microphone {
  const RustMicrophone();

  @override
  bool get supported => isWindows && bridge.micSupported();

  @override
  void setEffects(MicEffects effects) => bridge.micSet(options: _options(effects));

  static bridge.MicOptions _options(MicEffects e) => bridge.MicOptions(
    noise: switch (e.noise) {
      final n? => bridge.MicNoise(sample: Float32List.fromList(n.sample), reduceDb: n.reduce),
      null => null,
    },
    clicks: e.clicks,
    gateDb: e.gateDb,
    gainDb: e.gainDb,
    lowCut: switch (e.lowCut) {
      final c? => bridge.MicLowCut(hz: c.hz, slope: c.slope),
      null => null,
    },
    eq: [for (final p in e.eq) bridge.MicBand(hz: p.hz, gainDb: p.gain, q: p.q)],
    autoGain: e.autoGain,
    whisperDb: e.whisper,
    normalDb: e.normal,
    shoutDb: e.shout,
    compress: e.compress,
    deess: e.deess,
    limiter: switch (e.limiter) {
      final l? => bridge.MicLimiter(ceilingDb: l.ceiling, releaseMs: l.release),
      null => null,
    },
  );

  @override
  void preview(MicEffects? effects) => bridge.micPreview(options: effects == null ? null : _options(effects));

  @override
  Duration delay(MicEffects effects) =>
      Duration(microseconds: (bridge.micDelay(options: _options(effects)) * 1000).round());

  @override
  double autoGain() => bridge.micAutoGain();

  @override
  void setAutoGain(double db) => bridge.micSetAutoGain(db: db);

  @override
  double gainFor(double voice) => bridge.micGainFor(voiceDb: voice);

  @override
  void holdVolume(bool on) => bridge.micHoldVolume(enabled: on);

  @override
  Future<void> prepare() => bridge.micPrepare();

  @override
  bool attach() => bridge.micAttach();

  @override
  Future<void> testStart({required String microphone, required String speaker}) =>
      bridge.micTestStart(microphone: microphone, speaker: speaker);

  @override
  void testListen(bool on) => bridge.micTestListen(enabled: on);

  @override
  Future<List<double>> learnNoise() => bridge.micLearnNoise();

  @override
  Future<double?> measureVoice(Duration time) => bridge.micMeasureVoice(ms: time.inMilliseconds);

  @override
  Future<void> sampleKeep(String path, {required bool more}) => bridge.micSampleKeep(path: path, more: more);

  @override
  Future<List<EqPoint>> voiceTone() async => [
    for (final b in await bridge.micVoiceTone()) EqPoint(b.hz, b.gainDb, b.q),
  ];

  @override
  Future<void> samplePlay(String path, {required String speaker}) => bridge.micSamplePlay(path: path, speaker: speaker);

  @override
  void sampleStop() => bridge.micSampleStop();

  @override
  double? samplePosition() => bridge.micSamplePosition();

  @override
  double testLevel() => bridge.micTestLevel();

  @override
  FrequencyView testSpectrum() {
    final s = bridge.micTestSpectrum();
    return FrequencyView(sound: s.before, result: s.after);
  }

  @override
  List<double> response() => bridge.micResponse();

  @override
  Future<void> testStop() => bridge.micTestStop();
}

final microphoneProvider = Provider<Microphone>((ref) => const RustMicrophone());

/// Recorded noise samples: every microphone has its own (device → loudness by
/// frequency), stored on the device next to the settings.
class NoiseSamples extends Notifier<Map<String, List<double>>> {
  static const key = 'calls.mic_noise_samples';

  @override
  Map<String, List<double>> build() {
    try {
      final raw = jsonDecode(ref.watch(settingsBackendProvider).load()[key] ?? '{}') as Map<String, dynamic>;
      return {
        for (final e in raw.entries) e.key: [for (final v in e.value as List) (v as num).toDouble()],
      };
    } catch (_) {
      return const {};
    }
  }

  /// Record the noise of the chosen microphone; `false` if nothing was heard.
  Future<bool> record() async {
    final device = ref.read(settingsProvider.notifier).valueOf(microphoneSetting);
    final sample = await ref.read(microphoneProvider).learnNoise();
    if (sample.isEmpty || !ref.mounted) return false;
    // A tenth of a decibel is more than enough.
    state = {
      ...state,
      device: [for (final v in sample) (v * 10).round() / 10],
    };
    unawaited(ref.read(settingsBackendProvider).save(key, jsonEncode(state)));
    return true;
  }
}

final noiseSamplesProvider = NotifierProvider<NoiseSamples, Map<String, List<double>>>(NoiseSamples.new);

/// The sample that is being removed now: noise removal is on and the current
/// microphone has one.
final activeNoiseProvider = Provider<List<double>?>((ref) {
  if (!ref.watch(microphoneProvider).supported || !readSetting(ref, micDenoiseSetting)) return null;
  return ref.watch(noiseSamplesProvider)[readSetting(ref, microphoneSetting)];
});

/// The effects these settings ask for. [read] gives the value of a setting,
/// [noise] and [voice] are what was recorded and measured with this microphone.
MicEffects micEffectsOf(
  T Function<T extends Object>(Setting<T>) read, {
  required List<double>? noise,
  required MicVoice? voice,
}) {
  double? strength(RangeSetting s) {
    final v = read(s);
    return v < 1 ? null : v;
  }

  final threshold = read(micThresholdSetting);
  return MicEffects(
    noise: noise == null || !read(micDenoiseSetting) ? null : (sample: noise, reduce: read(micDenoiseAmountSetting)),
    clicks: read(micClicksSetting),
    gateDb: read(micAutoSetting) ? null : threshold,
    gainDb: read(micGainSetting),
    lowCut: read(highPassSetting) ? (hz: read(highPassHzSetting), slope: read(highPassSlopeSetting)) : null,
    eq: read(micEqSetting) ? read(micEqPointsSetting) : const [],
    autoGain: read(autoGainSetting),
    whisper: voice?.whisper,
    normal: voice?.normal,
    shout: voice?.shout,
    compress: strength(micCompressSetting),
    deess: strength(micDeessSetting),
    limiter: read(micLimiterSetting)
        ? (ceiling: read(micLimiterLevelSetting), release: read(micLimiterReleaseSetting))
        : null,
  );
}

/// The current effects of the chosen microphone.
final currentMicEffectsProvider = Provider<MicEffects>((ref) {
  final device = readSetting(ref, microphoneSetting);
  return micEffectsOf(
    <T extends Object>(s) => readSetting(ref, s),
    noise: ref.watch(noiseSamplesProvider)[device],
    voice: ref.watch(micVoicesProvider)[device],
  );
});

/// Keeps the processing in the core equal to the settings; lives as long as the
/// app runs.
final micEffectsProvider = Provider<void>((ref) {
  final effects = ref.watch(currentMicEffectsProvider);
  final mic = ref.read(microphoneProvider);
  if (mic.supported) mic.setEffects(effects);
});

const _learnedKey = 'calls.mic_learned';

Map<String, Object?> _learned(SettingsBackend store) {
  try {
    return jsonDecode(store.load()[_learnedKey] ?? '{}') as Map<String, Object?>;
  } catch (_) {
    return {};
  }
}

/// The gain for a microphone is known without a call: use it now and later.
void rememberAutoGain(Ref ref, String device, double db) {
  ref.read(microphoneProvider).setAutoGain(db);
  final store = ref.read(settingsBackendProvider);
  unawaited(store.save(_learnedKey, jsonEncode({..._learned(store), device: db})));
}

/// Remembers what the automatic gain settled on for every microphone: a new
/// call starts with the right volume. Lives as long as the app runs.
final micMemoryProvider = Provider<void>((ref) {
  final mic = ref.read(microphoneProvider);
  final device = readSetting(ref, microphoneSetting);
  if (!mic.supported || !readSetting(ref, autoGainSetting)) return;
  final store = ref.read(settingsBackendProvider);
  var last = (_learned(store)[device] as num?)?.toDouble() ?? 0;
  mic.setAutoGain(last);
  void save() {
    final now = mic.autoGain();
    if ((now - last).abs() < 0.5) return;
    last = now;
    unawaited(store.save(_learnedKey, jsonEncode({..._learned(store), device: now})));
  }

  final timer = Timer.periodic(const Duration(seconds: 15), (_) => save());
  ref.onDispose(() {
    timer.cancel();
    save();
  });
});

/// Whether "Hear myself" is on: the call does not hear me meanwhile.
class MicListening extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) {
    // The page may close together with the whole app.
    if (!ref.mounted || state == on) return;
    ref.read(microphoneProvider).testListen(on);
    state = on;
  }
}

final micListeningProvider = NotifierProvider<MicListening, bool>(MicListening.new);
