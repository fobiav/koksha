// What is done to the sound of the microphone, and its test ("Hear myself"). The core
// processes the sound (`rust/src/mic`); on Android it comes to the core through `PhoneVoice.kt`.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show EqPoint, FrequencyView;
import '../extensions/extensions.dart';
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
    this.order = MicModule.values,
    this.voice,
    this.usualNoise = false,
    this.declip = false,
    this.noise,
    this.clicks = false,
    this.gate,
    this.gainDb = 0,
    this.lowCut,
    this.eq = const [],
    this.autoGainTo,
    this.whisper,
    this.normal,
    this.shout,
    this.deess,
    this.compressor,
    this.limiter,
  });

  /// The modules one after another.
  final List<MicModule> order;

  /// The neural cleaning and what comes with it.
  final VoiceCleaning? voice;

  /// Noise is left to WebRTC: it takes next to nothing of the processor.
  final bool usualNoise;

  /// Draw the cut tops of the wave, before everything else ([VoiceCleaning.declip] does the same).
  final bool declip;

  /// The recorded noise to remove and by how much, dB.
  final ({List<double> sample, double reduce})? noise;

  /// Remove clicks of the mouse and the keyboard without the network.
  final bool clicks;

  /// `null` means the microphone is always open.
  final GateValues? gate;
  final double gainDb;

  /// Low cut: from which frequency and how sharply (dB per octave).
  final ({double hz, int slope})? lowCut;

  /// Equalizer points.
  final List<EqPoint> eq;

  /// The volume the older automatic gain brings the voice to, dB.
  final double? autoGainTo;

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

/// The neural cleaning of the voice and what comes with it: the usual processing is only this.
class VoiceCleaning {
  const VoiceCleaning({
    this.noise = 0,
    this.even = 0,
    this.clicks = false,
    this.silence = 0,
    this.lows = false,
    this.gain = false,
    this.target = -25,
    this.declip = false,
  });

  /// How much the noise is lowered at most, dB; 0: not at all.
  final double noise;

  /// How much loud words are lowered, 0…1.
  final double even;
  final bool clicks;

  /// Silence between words, 0…1.
  final double silence;

  /// Remove the hum below a voice and the air of "b" and "p".
  final bool lows;

  /// Bring the voice to [target], dB.
  final bool gain;
  final double target;

  /// Draw the tops of the wave that the microphone has cut off.
  final bool declip;
}

/// How noise removal is doing.
enum VoiceState {
  fine,

  /// Has not started; everything else works.
  broken,

  /// Too much for this computer now: WebRTC removes the noise until there is time for it again.
  slow,
}

/// The microphone in the core (a fake in tests).
abstract interface class Microphone {
  bool get supported;

  /// Takes effect at once, in a call and in the test.
  void setEffects(MicEffects effects);
  VoiceState voiceState();

  /// Why noise removal has not started.
  String? voiceProblem();

  /// What the cleaning has learned about the microphone; remembered for
  /// every one of them.
  List<double> voiceMemory();
  void setVoiceMemory(List<double> memory);

  /// What the older automatic gain settled on, dB; remembered for every microphone.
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
  Future<bool> attach();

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
  bool get supported => bridge.micSupported();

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
    order: [
      for (final m in e.order)
        switch (m) {
          MicModule.noise => bridge.MicModule.noise,
          MicModule.eq => bridge.MicModule.eq,
          MicModule.voice => bridge.MicModule.voice,
          MicModule.gate => bridge.MicModule.gate,
          MicModule.deesser => bridge.MicModule.deEsser,
          MicModule.compressor => bridge.MicModule.compressor,
        },
    ],
    voice: switch (e.voice) {
      final v? => bridge.MicVoice(
        noiseDb: v.noise,
        even: v.even,
        clicks: v.clicks,
        silence: v.silence,
        lows: v.lows,
        gain: v.gain,
        targetDb: v.target,
        declip: v.declip,
      ),
      null => null,
    },
    declip: e.declip,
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
    autoGainTo: e.autoGainTo,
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
  Future<bool> attach() async =>
      bridge.micAttach() &&
      (!isAndroid || (await const MethodChannel('koksha/voice').invokeMethod<bool>('attach') ?? false));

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

/// Whether the person's own rack works in place of the usual processing: the extension is on and not
/// paused.
final micTunedProvider = Provider<bool>(
  (ref) =>
      testsVoice &&
      ref.watch(microphoneProvider).supported &&
      ref.watch(extensionsProvider.select((s) => s.item(microphoneExtension)?.running ?? false)),
);

/// The compressor as it is set. [read] gives the value of a setting.
CompressorValues compressorOf(T Function<T extends Object>(Setting<T>) read) => (
  threshold: read(micCompressorThresholdSetting),
  ratio: read(micCompressorRatioSetting),
  attack: read(micCompressorAttackSetting),
  release: read(micCompressorReleaseSetting),
  knee: read(micCompressorKneeSetting),
  makeup: read(micCompressorMakeupSetting),
);

/// The rack as it is set. [read] gives the value of a setting, [noise] and [voice] are what was
/// recorded and measured with this microphone.
MicEffects rackEffects(
  T Function<T extends Object>(Setting<T>) read, {
  required List<double>? noise,
  required MicVoice? voice,
}) {
  final cleaned = read(micNoiseWaySetting) == MicWay.fresh;
  final gain = read(micGainWaySetting);
  final clicks = read(micClicksWaySetting);
  return MicEffects(
    order: read(micOrderSetting),
    voice: VoiceCleaning(
      noise: cleaned ? read(micCleanSetting) : 0,
      even: read(micEvenSetting) / 100,
      clicks: cleaned && clicks == MicWay.fresh,
      silence: cleaned ? read(micSilenceSetting) / 100 : 0,
      lows: read(micLowCutSetting),
      gain: gain == MicWay.fresh,
      target: read(micVolumeSetting),
    ),
    usualNoise: read(micNoiseWaySetting) == MicWay.former,
    declip: read(micDeclipSetting),
    noise: noise != null && read(micDenoiseSetting) ? (sample: noise, reduce: read(micDenoiseAmountSetting)) : null,
    clicks: clicks == MicWay.former,
    gate: read(micGateSetting)
        ? (
            threshold: read(micThresholdSetting),
            reduce: read(micGateReduceSetting),
            hold: read(micGateHoldSetting),
            release: read(micGateReleaseSetting),
          )
        : null,
    gainDb: gain == MicWay.off ? read(micGainSetting) : 0,
    lowCut: read(micLowCutSetting) ? (hz: read(micLowCutHzSetting), slope: read(micLowCutSlopeSetting)) : null,
    eq: read(micEqSetting) ? read(micEqPointsSetting) : const [],
    autoGainTo: gain == MicWay.former ? read<double>(micVolumeSetting) : null,
    whisper: voice?.whisper,
    normal: voice?.normal,
    shout: voice?.shout,
    deess: read(micDeessSetting) ? (hz: read(micDeessHzSetting), reduce: read(micDeessReduceSetting)) : null,
    compressor: read(micCompressorSetting) ? compressorOf(read) : null,
    limiter: read(micLimiterSetting)
        ? (ceiling: read(micLimiterLevelSetting), release: read(micLimiterReleaseSetting))
        : null,
  );
}

/// The volume the older automatic gain has always brought the voice to, dB.
const legacyVolume = -24.0;

/// The processing from before the neural network. [read] gives the value of a setting, [voice] is
/// what was measured with this microphone.
MicEffects legacyEffects(T Function<T extends Object>(Setting<T>) read, {required MicVoice? voice}) => MicEffects(
  usualNoise: read(legacyNoiseSetting),
  clicks: read(legacyClicksSetting),
  lowCut: read(micLowCutSetting) ? (hz: read(micLowCutHzSetting), slope: read(micLowCutSlopeSetting)) : null,
  autoGainTo: read(legacyGainSetting) ? legacyVolume : null,
  whisper: voice?.whisper,
  normal: voice?.normal,
  shout: voice?.shout,
);

/// What the chosen level asks for. [read] gives the value of a setting.
VoiceCleaning levelCleaning(T Function<T extends Object>(Setting<T>) read) {
  final s = voiceSwitches[read<VoiceLevel>(voiceLevelSetting)];
  if (s == null) return const VoiceCleaning();
  final noise = read(s.noise);
  return VoiceCleaning(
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
    silence: noise != VoiceStrength.off && s.silence != null && read(s.silence!) ? 1 : 0,
    lows: true,
    gain: read(s.gain),
    target: read(voiceVolumeSetting),
    declip: read(s.declip),
  );
}

/// The same on a phone, which has a few settings of its own.
VoiceCleaning phoneCleaning(T Function<T extends Object>(Setting<T>) read) {
  final s = voiceSwitches[VoiceLevel.usual]!;
  final network = read<PhoneNoise>(phoneNoiseSetting) == PhoneNoise.network;
  return VoiceCleaning(
    noise: network ? 18 : 0,
    even: 0.3,
    clicks: network,
    lows: true,
    gain: read(s.gain),
    target: read(voiceVolumeSetting),
    declip: read(s.declip),
  );
}

/// What is done to the chosen microphone now.
final currentMicEffectsProvider = Provider<MicEffects>((ref) {
  T read<T extends Object>(Setting<T> s) => readSetting(ref, s);
  if (isAndroid) {
    return MicEffects(voice: phoneCleaning(read), usualNoise: read<PhoneNoise>(phoneNoiseSetting) == PhoneNoise.usual);
  }
  final tuned = ref.watch(micTunedProvider);
  if (!tuned && read(voiceVersionSetting) == VoiceVersion.fresh) return MicEffects(voice: levelCleaning(read));
  final device = read(microphoneSetting);
  final voice = ref.watch(micVoicesProvider)[device];
  if (!tuned) return legacyEffects(read, voice: voice);
  return rackEffects(read, noise: ref.watch(noiseSamplesProvider)[device], voice: voice);
});

/// Keeps the processing in the core equal to the settings; lives as long as the
/// app runs.
final micEffectsProvider = Provider<void>((ref) {
  final effects = ref.watch(currentMicEffectsProvider);
  final mic = ref.read(microphoneProvider);
  if (mic.supported) mic.setEffects(effects);
});

/// How noise removal is doing while someone looks at it.
final voiceStateProvider = StreamProvider.autoDispose<VoiceState>((ref) async* {
  final mic = ref.watch(microphoneProvider);
  if (!mic.supported) return;
  yield mic.voiceState();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => mic.voiceState()).distinct();
});

/// Remembers what the cleaning has learned about every microphone: the
/// first words of the next talk sound right at once. Also writes to the journal when noise
/// removal has trouble. Lives as long as the app runs.
final voiceMemoryProvider = Provider<void>((ref) {
  const key = 'calls.voice_memory';
  final mic = ref.read(microphoneProvider);
  if (!mic.supported) return;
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

/// Remembers what the older automatic gain settled on for every microphone: a new
/// call starts with the right volume. Lives as long as the app runs.
final micMemoryProvider = Provider<void>((ref) {
  final mic = ref.read(microphoneProvider);
  final device = readSetting(ref, microphoneSetting);
  if (!ref.watch(currentMicEffectsProvider.select((e) => e.autoGainTo != null))) return;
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
