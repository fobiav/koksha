// Filters, sensitivity threshold, gain and microphone test ("Hear myself"). The core
// processes the sound (`rust/src/mic`), only on Windows so far.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show EqPoint, FrequencyView;
import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/mic.dart' as bridge;
import '../settings/setting.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'mic_calibration.dart' show MicVoice, micVoicesProvider;

/// The gate: how much quieter pauses get (60 dB is silence), times in ms.
typedef GateValues = ({double threshold, double reduce, double hold, double release});

/// The de-esser: hissing above `hz` gets quieter by up to `reduce`, dB.
typedef DeEsserValues = ({double hz, double reduce});

/// The compressor; times in ms.
typedef CompressorValues = ({
  double threshold,
  double ratio,
  double attack,
  double release,
  double knee,
  double makeup,
});

/// What every module is doing, dB: peaks of the sound and changes of the volume.
class VoiceMeters {
  const VoiceMeters({
    this.input = -120,
    this.output = -120,
    this.gate = 0,
    this.deess = 0,
    this.compressorInput = -120,
    this.compressor = 0,
    this.limiter = 0,
  });

  final double input;
  final double output;
  final double gate;
  final double deess;
  final double compressorInput;
  final double compressor;
  final double limiter;
}

/// What to do with the microphone sound.
class MicEffects {
  const MicEffects({
    this.noise,
    this.clicks = false,
    this.gate,
    this.gainDb = 0,
    this.lowCut,
    this.eq = const [],
    this.autoGain = false,
    this.whisper,
    this.normal,
    this.shout,
    this.deess,
    this.compressor,
    this.limiter,
  });

  /// The recorded noise to remove and by how much, dB.
  final ({List<double> sample, double reduce})? noise;

  /// Remove clicks of the mouse and the keyboard.
  final bool clicks;

  /// `null` means the microphone is always open.
  final GateValues? gate;
  final double gainDb;

  /// Low cut: from which frequency and how sharply (dB per octave).
  final ({double hz, int slope})? lowCut;

  /// Equalizer points.
  final List<EqPoint> eq;
  final bool autoGain;

  /// Volume of the whisper, of the usual voice and of the shout, dB: what the
  /// automatic gain goes by (see `MicVoices`).
  final double? whisper;
  final double? normal;
  final double? shout;

  final DeEsserValues? deess;
  final CompressorValues? compressor;

  /// Never louder than `ceiling`, dB; recovers in about `release` ms.
  final ({double ceiling, double release})? limiter;
}

/// What the new processing does with the voice.
class NewVoice {
  const NewVoice({
    this.noise = 0,
    this.even = 0,
    this.clicks = false,
    this.silence = false,
    this.gain = false,
    this.target = -25,
    this.declip = false,
  });

  /// How much the noise is lowered at most, dB; 0: not at all.
  final double noise;

  /// How much loud words are lowered, 0…1.
  final double even;
  final bool clicks;

  /// Silence between words.
  final bool silence;

  /// Bring the voice to [target], dB.
  final bool gain;
  final double target;

  /// Draw the tops of the wave that the microphone has cut off.
  final bool declip;
}

/// How noise removal of the new processing is doing.
enum VoiceState {
  fine,

  /// Has not started; everything else works.
  broken,

  /// Too much for this computer, so it is off.
  slow,
}

/// The microphone in the core (a fake in tests).
abstract interface class Microphone {
  bool get supported;

  /// The new processing; `null`: the old one works, by [setEffects]. Takes effect
  /// at once.
  void setVoice(NewVoice? voice);
  VoiceState voiceState();

  /// Why noise removal has not started.
  String? voiceProblem();

  /// What the new processing has learned about the microphone; remembered for
  /// every one of them.
  List<double> voiceMemory();
  void setVoiceMemory(List<double> memory);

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

  /// Play the sample over and over, processed like the microphone.
  Future<void> samplePlay(String path, {required String speaker});
  void sampleStop();

  /// Which part of the sample has been played, 0…1; `null` when it is silent.
  double? samplePosition();

  /// How much later the voice is heard because of these effects.
  Duration delay(MicEffects effects);

  /// Volume since the last call, dB (0 is the maximum).
  double testLevel();

  /// What the modules have been doing since the last call.
  VoiceMeters testMeters();

  /// How loud a sound of every volume in [levels] comes out of the compressor.
  List<double> compressorCurve(CompressorValues values, List<double> levels);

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
  void setVoice(NewVoice? voice) => bridge.micSetVoice(
    voice: voice == null
        ? null
        : bridge.MicVoice(
            noiseDb: voice.noise,
            even: voice.even,
            clicks: voice.clicks,
            silence: voice.silence,
            gain: voice.gain,
            targetDb: voice.target,
            declip: voice.declip,
          ),
  );

  @override
  VoiceState voiceState() => switch (bridge.micVoiceState()) {
    bridge.MicVoiceState.fine => VoiceState.fine,
    bridge.MicVoiceState.broken => VoiceState.broken,
    bridge.MicVoiceState.slow => VoiceState.slow,
  };

  @override
  String? voiceProblem() => bridge.micVoiceProblem();

  @override
  List<double> voiceMemory() => bridge.micVoiceMemory();

  @override
  void setVoiceMemory(List<double> memory) => bridge.micSetVoiceMemory(memory: Float32List.fromList(memory));

  @override
  void setEffects(MicEffects effects) => bridge.micSet(options: _options(effects));

  static bridge.MicOptions _options(MicEffects e) => bridge.MicOptions(
    noise: switch (e.noise) {
      final n? => bridge.MicNoise(sample: Float32List.fromList(n.sample), reduceDb: n.reduce),
      null => null,
    },
    clicks: e.clicks,
    gate: switch (e.gate) {
      final g? => bridge.MicGate(
        thresholdDb: g.threshold,
        reduceDb: g.reduce >= 60 ? 80 : g.reduce,
        holdMs: g.hold,
        releaseMs: g.release,
      ),
      null => null,
    },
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
    deess: switch (e.deess) {
      final d? => bridge.MicDeEsser(hz: d.hz, reduceDb: d.reduce),
      null => null,
    },
    compressor: switch (e.compressor) {
      final c? => _compressor(c),
      null => null,
    },
    limiter: switch (e.limiter) {
      final l? => bridge.MicLimiter(ceilingDb: l.ceiling, releaseMs: l.release),
      null => null,
    },
  );

  static bridge.MicCompressor _compressor(CompressorValues c) => bridge.MicCompressor(
    thresholdDb: c.threshold,
    ratio: c.ratio,
    attackMs: c.attack,
    releaseMs: c.release,
    kneeDb: c.knee,
    makeupDb: c.makeup,
  );

  @override
  List<double> compressorCurve(CompressorValues values, List<double> levels) =>
      bridge.micCompressorCurve(options: _compressor(values), levels: Float32List.fromList(levels));

  @override
  VoiceMeters testMeters() {
    final m = bridge.micTestMeters();
    return VoiceMeters(
      input: m.input,
      output: m.output,
      gate: m.gate,
      deess: m.deess,
      compressorInput: m.compressorInput,
      compressor: m.compressor,
      limiter: m.limiter,
    );
  }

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

/// Whether the voice is processed the new way.
final newVoiceOnProvider = Provider<bool>(
  (ref) => ref.watch(microphoneProvider).supported && readSetting(ref, voiceVersionSetting) == VoiceVersion.fresh,
);

/// The sample that is being removed now: the rack and noise removal are on and
/// the current microphone has one.
final activeNoiseProvider = Provider<List<double>?>((ref) {
  if (!ref.watch(microphoneProvider).supported || ref.watch(newVoiceOnProvider)) return null;
  if (!readSetting(ref, voiceRackSetting) || !readSetting(ref, micDenoiseSetting)) return null;
  return ref.watch(noiseSamplesProvider)[readSetting(ref, microphoneSetting)];
});

/// The compressor as it is set. [read] gives the value of a setting.
CompressorValues compressorOf(T Function<T extends Object>(Setting<T>) read) => (
  threshold: read(micCompressorThresholdSetting),
  ratio: read(micCompressorRatioSetting),
  attack: read(micCompressorAttackSetting),
  release: read(micCompressorReleaseSetting),
  knee: read(micCompressorKneeSetting),
  makeup: read(micCompressorMakeupSetting),
);

/// The effects these settings ask for. [read] gives the value of a setting,
/// [noise] and [voice] are what was recorded and measured with this microphone.
/// Without the voice rack the voice is left as it is, only at the right volume and without the lows if
/// asked.
MicEffects micEffectsOf(
  T Function<T extends Object>(Setting<T>) read, {
  required List<double>? noise,
  required MicVoice? voice,
}) {
  final rack = read(voiceRackSetting);
  bool on(ToggleSetting module) => rack && read(module);
  final measured = rack ? voice : null;
  return MicEffects(
    noise: noise != null && on(micDenoiseSetting) ? (sample: noise, reduce: read(micDenoiseAmountSetting)) : null,
    clicks: read(micClicksSetting),
    gate: on(micGateSetting)
        ? (
            threshold: read(micThresholdSetting),
            reduce: read(micGateReduceSetting),
            hold: read(micGateHoldSetting),
            release: read(micGateReleaseSetting),
          )
        : null,
    gainDb: read(micGainSetting),
    lowCut: read(micLowCutSetting) ? (hz: read(micLowCutHzSetting), slope: read(micLowCutSlopeSetting)) : null,
    eq: on(micEqSetting) ? read(micEqPointsSetting) : const [],
    autoGain: read(autoGainSetting),
    whisper: measured?.whisper,
    normal: measured?.normal,
    shout: measured?.shout,
    deess: on(micDeessSetting) ? (hz: read(micDeessHzSetting), reduce: read(micDeessReduceSetting)) : null,
    compressor: on(micCompressorSetting) ? compressorOf(read) : null,
    limiter: on(micLimiterSetting)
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

/// What the chosen level asks for. [read] gives the value of a setting.
NewVoice newVoiceOf(T Function<T extends Object>(Setting<T>) read) {
  final s = voiceSwitches[read<VoiceLevel>(voiceLevelSetting)];
  if (s == null) return const NewVoice();
  final noise = read(s.noise);
  return NewVoice(
    noise: switch (noise) {
      VoiceStrength.off => 0,
      VoiceStrength.on => 18,
      VoiceStrength.most => 40,
    },
    even: switch (read(s.even)) {
      VoiceStrength.off => 0,
      VoiceStrength.on => 0.3,
      VoiceStrength.most => 1,
    },
    clicks: noise != VoiceStrength.off && read(s.clicks),
    silence: noise != VoiceStrength.off && s.silence != null && read(s.silence!),
    gain: read(s.gain),
    target: read(voiceVolumeSetting),
    declip: read(s.declip),
  );
}

/// Keeps the processing in the core equal to the settings; lives as long as the
/// app runs.
final micEffectsProvider = Provider<void>((ref) {
  final effects = ref.watch(currentMicEffectsProvider);
  final fresh = ref.watch(newVoiceOnProvider) ? newVoiceOf(<T extends Object>(s) => readSetting(ref, s)) : null;
  final mic = ref.read(microphoneProvider);
  if (!mic.supported) return;
  mic
    ..setEffects(effects)
    ..setVoice(fresh);
});

/// How noise removal is doing while someone looks at it.
final voiceStateProvider = StreamProvider.autoDispose<VoiceState>((ref) async* {
  final mic = ref.watch(microphoneProvider);
  if (!ref.watch(newVoiceOnProvider)) return;
  yield mic.voiceState();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => mic.voiceState()).distinct();
});

/// Remembers what the new processing has learned about every microphone: the
/// first words of the next talk sound right at once. Also writes to the journal when noise
/// removal has trouble. Lives as long as the app runs.
final voiceMemoryProvider = Provider<void>((ref) {
  const key = 'calls.voice_memory';
  if (!ref.watch(newVoiceOnProvider)) return;
  final mic = ref.read(microphoneProvider);
  final store = ref.read(settingsBackendProvider);
  final device = readSetting(ref, microphoneSetting);
  Map<String, Object?> all() {
    try {
      return jsonDecode(store.load()[key] ?? '{}') as Map<String, Object?>;
    } catch (_) {
      return {};
    }
  }

  var last = switch (all()[device]) {
    final List<Object?> v => [for (final n in v) (n as num).toDouble()],
    _ => const <double>[],
  };
  mic.setVoiceMemory(last);
  var state = VoiceState.fine;
  void look() {
    final now = mic.voiceMemory();
    if (now.isNotEmpty && !listEquals(now, last)) {
      last = now;
      // Six digits are more than the ear can tell.
      final short = [for (final v in now) double.parse(v.toStringAsPrecision(6))];
      unawaited(store.save(key, jsonEncode({...all(), device: short})));
    }
    final next = mic.voiceState();
    if (next != state) appLog.add('Microphone', 'noise removal: ${next.name} ${mic.voiceProblem() ?? ''}'.trimRight());
    state = next;
  }

  final timer = Timer.periodic(const Duration(seconds: 15), (_) => look());
  ref.onDispose(() {
    timer.cancel();
    look();
  });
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

/// How I listen to myself.
enum MicListen {
  off,

  /// "Hear myself": the call does not hear me meanwhile.
  alone,

  /// Monitoring: the call goes on hearing me.
  live,
}

class MicListening extends Notifier<MicListen> {
  @override
  MicListen build() => MicListen.off;

  void set(MicListen how) {
    // The page may close together with the whole app.
    if (!ref.mounted || state == how) return;
    ref.read(microphoneProvider).testListen(how != MicListen.off);
    state = how;
  }
}

final micListeningProvider = NotifierProvider<MicListening, MicListen>(MicListening.new);
