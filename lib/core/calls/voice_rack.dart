// The voice rack: modules (noise, gate, equalizer, compressor…) with presets, own
// and ready-made, the way sound editors do it. A preset is nothing but values of
// ordinary settings.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show EqPoint;
import '../messaging/messaging.dart' show dataDirProvider;
import '../settings/setting.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'mic_calibration.dart';
import 'microphone.dart';

/// A recording of the voice (a file on this computer, it goes nowhere) and the
/// equalizer that suits it.
class VoiceSample {
  const VoiceSample(this.file, [this.tone = const []]);

  /// Name in the folder of samples.
  final String file;
  final List<EqPoint> tone;
}

/// Recorded voices: every microphone has its own.
class VoiceSamples extends Notifier<Map<String, VoiceSample>> {
  static const key = 'calls.mic_voice_samples';

  /// How long the separate recording takes.
  static const time = Duration(seconds: 10);

  @override
  Map<String, VoiceSample> build() {
    try {
      final raw = jsonDecode(ref.watch(settingsBackendProvider).load()[key] ?? '{}') as Map<String, dynamic>;
      return {
        for (final MapEntry(key: device, value: v) in raw.entries)
          device: VoiceSample(
            (v as Map)['file'] as String,
            micEqPointsSetting.decode(v['tone'] as String? ?? '') ?? const [],
          ),
      };
    } catch (_) {
      return const {};
    }
  }

  Future<String> pathOf(VoiceSample s) async => '${await ref.read(dataDirProvider.future)}/voice/${s.file}';

  /// Keep the voice the microphone has just measured; [more]: after what is
  /// already recorded. The equalizer goes by the usual voice only.
  Future<void> keep(String device, {required bool more}) async {
    final mic = ref.read(microphoneProvider);
    final old = state[device];
    final file = old?.file ?? '${DateTime.now().microsecondsSinceEpoch}.wav';
    final sample = VoiceSample(file, more && old != null ? old.tone : await mic.voiceTone());
    await mic.sampleKeep(await pathOf(sample), more: more && old != null);
    if (!ref.mounted) return;
    state = {...state, device: sample};
    final raw = {
      for (final MapEntry(:key, :value) in state.entries)
        key: {'file': value.file, 'tone': micEqPointsSetting.encode(value.tone)},
    };
    unawaited(ref.read(settingsBackendProvider).save(key, jsonEncode(raw)));
  }

  /// Record the chosen microphone; `false`: nobody spoke. Needs the running
  /// test ([micTestProvider]).
  Future<bool> record() async {
    final device = ref.read(settingsProvider.notifier).valueOf(microphoneSetting);
    if (await ref.read(microphoneProvider).measureVoice(time) == null) return false;
    if (ref.mounted) await keep(device, more: false);
    return true;
  }
}

final voiceSamplesProvider = NotifierProvider<VoiceSamples, Map<String, VoiceSample>>(VoiceSamples.new);

/// A module of the rack in the order the sound goes through them: its switch and
/// its numbers.
class RackModule {
  const RackModule(this.on, this.values);

  final ToggleSetting on;
  final List<Setting<Object>> values;
}

final List<RackModule> rackModules = [
  RackModule(micDenoiseSetting, [micDenoiseAmountSetting]),
  RackModule(micLowCutSetting, [micLowCutHzSetting, micLowCutSlopeSetting]),
  RackModule(micEqSetting, [micEqPointsSetting]),
  RackModule(micGateSetting, [micThresholdSetting, micGateReduceSetting, micGateHoldSetting, micGateReleaseSetting]),
  RackModule(micDeessSetting, [micDeessHzSetting, micDeessReduceSetting]),
  RackModule(micCompressorSetting, [
    micCompressorThresholdSetting,
    micCompressorRatioSetting,
    micCompressorAttackSetting,
    micCompressorReleaseSetting,
    micCompressorKneeSetting,
    micCompressorMakeupSetting,
  ]),
  RackModule(micLimiterSetting, [micLimiterLevelSetting, micLimiterReleaseSetting]),
];

/// Everything a preset decides.
final List<Setting<Object>> _tuned = [
  for (final m in rackModules) ...[m.on, ...m.values],
];

typedef RackValues = Map<Setting<Object>, Object>;

T _valueIn<T extends Object>(RackValues values, Setting<T> s) => (values[s] ?? s.defaultValue) as T;

/// Presets that come with the app.
enum FactoryPreset {
  /// Nothing but the low cut and the limiter: a clean start for own tuning.
  clean,

  /// The voice as it is, slightly evened out.
  natural,

  /// A whisper and a shout are heard alike.
  even,

  /// Dense and warm, like a radio host.
  studio,

  /// A loud room.
  noisy,
}

/// The equalizer [tone] with [extra] on top; the core takes a limited number of
/// points.
List<EqPoint> _withTone(List<EqPoint> tone, List<EqPoint> extra) {
  final out = [...tone];
  for (final e in extra) {
    final i = out.indexWhere((p) => (log(p.hz / e.hz) / ln2).abs() < 0.4);
    if (i >= 0) {
      out[i] = EqPoint(out[i].hz, out[i].gain + e.gain, out[i].q);
    } else if (out.length < EqualizerSetting.maxPoints) {
      out.add(e);
    }
  }
  return out;
}

/// The usual volume of a voice after the automatic gain, dB (`AUTO_TARGET` in the
/// core).
const _usualVoice = -23.5;

/// The values of a ready-made preset for a microphone: its own voice and noise
/// matter. [level] is the volume at which the voice comes to the compressor.
RackValues factoryValues(
  FactoryPreset preset, {
  double level = _usualVoice,
  MicVoice? voice,
  VoiceSample? sample,
  bool noise = false,
}) {
  final tone = sample?.tone ?? const <EqPoint>[];
  RackValues compress(
    double above,
    double ratio, {
    required double attack,
    required double release,
    double makeup = 0,
  }) => {
    micCompressorSetting: true,
    micCompressorThresholdSetting: (level + above).roundToDouble().clamp(
      micCompressorThresholdSetting.min,
      micCompressorThresholdSetting.max,
    ),
    micCompressorRatioSetting: ratio,
    micCompressorAttackSetting: attack,
    micCompressorReleaseSetting: release,
    micCompressorMakeupSetting: makeup,
  };
  RackValues lowCut(double hz, [int slope = 12]) => {
    micLowCutSetting: true,
    micLowCutHzSetting: hz,
    micLowCutSlopeSetting: slope,
  };
  RackValues limit(double ceiling) => {micLimiterSetting: true, micLimiterLevelSetting: ceiling};
  RackValues deess(double reduce) => {micDeessSetting: true, micDeessReduceSetting: reduce};

  final own = switch (preset) {
    FactoryPreset.clean => limit(-1),
    FactoryPreset.natural => {...lowCut(80), ...compress(4, 2, attack: 10, release: 150, makeup: 1), ...limit(-2)},
    FactoryPreset.even => {
      ...lowCut(100),
      if (tone.isNotEmpty) ...{micEqSetting: true, micEqPointsSetting: tone},
      ...deess(5),
      ...compress(-2, 3.5, attack: 5, release: 200, makeup: 5),
      ...limit(-3),
    },
    FactoryPreset.studio => {
      ...lowCut(90, 24),
      micEqSetting: true,
      micEqPointsSetting: _withTone(tone, const [EqPoint(125, 2.5), EqPoint(4000, 2), EqPoint(8000, 2)]),
      ...deess(8),
      ...compress(-5, 4, attack: 4, release: 120, makeup: 7),
      ...limit(-2),
    },
    FactoryPreset.noisy => {
      ...lowCut(120, 24),
      micDenoiseSetting: noise,
      // Quieter than the whisper is not a voice; without a measurement the
      // threshold would be a guess.
      if (voice?.whisper case final whisper?) ...{
        micGateSetting: true,
        micThresholdSetting: (whisper - 4).roundToDouble().clamp(micThresholdSetting.min, micThresholdSetting.max),
        micGateReduceSetting: 30.0,
      },
      ...compress(2, 2.5, attack: 8, release: 200, makeup: 2),
      ...limit(-3),
    },
  };
  return {for (final s in _tuned) s: own[s] ?? s.defaultValue};
}

/// Equal to the ear: what is turned off may be set to anything.
String _heard(RackValues v) => [
  for (final m in rackModules)
    if (_valueIn(v, m.on))
      for (final s in [m.on, ...m.values]) '${s.key}=${s.encode(v[s] ?? s.defaultValue)}',
].join(';');

/// Which preset is chosen: a ready-made or an own one.
sealed class RackPreset {
  const RackPreset();
}

class ReadyPreset extends RackPreset {
  const ReadyPreset(this.preset);

  final FactoryPreset preset;

  @override
  bool operator ==(Object other) => other is ReadyPreset && other.preset == preset;
  @override
  int get hashCode => preset.hashCode;
}

class OwnPreset extends RackPreset {
  const OwnPreset(this.name);

  final String name;

  @override
  bool operator ==(Object other) => other is OwnPreset && other.name == name;
  @override
  int get hashCode => name.hashCode;
}

/// Presets saved by the person, by name; stored on the device.
class OwnPresets extends Notifier<Map<String, RackValues>> {
  static const key = 'calls.voice_presets';

  @override
  Map<String, RackValues> build() {
    try {
      final raw = jsonDecode(ref.watch(settingsBackendProvider).load()[key] ?? '{}') as Map<String, dynamic>;
      return {
        for (final MapEntry(key: name, value: v) in raw.entries)
          name: {for (final s in _tuned) s: s.decode((v as Map)[s.key] as String? ?? '') ?? s.defaultValue},
      };
    } catch (_) {
      return const {};
    }
  }

  void _save(Map<String, RackValues> presets) {
    state = presets;
    final raw = {
      for (final MapEntry(key: name, value: v) in presets.entries)
        name: {for (final MapEntry(key: s, :value) in v.entries) s.key: s.encode(value)},
    };
    unawaited(ref.read(settingsBackendProvider).save(key, jsonEncode(raw)));
  }

  /// Keep the rack as it is now; the same name is replaced.
  void keep(String name) => _save({...state, name: rackNow(ref.read(settingsProvider.notifier).valueOf)});

  void remove(String name) => _save({...state}..remove(name));
}

final ownPresetsProvider = NotifierProvider<OwnPresets, Map<String, RackValues>>(OwnPresets.new);

/// The rack as it is set. [read] gives the value of a setting.
RackValues rackNow(T Function<T extends Object>(Setting<T>) read) => {for (final s in _tuned) s: read(s)};

/// Presets for the chosen microphone and what is set now.
class RackState {
  const RackState({required this.presets, required this.current, required this.sample});

  final Map<RackPreset, RackValues> presets;

  /// `null`: changed by hand.
  final RackPreset? current;
  final VoiceSample? sample;
}

final rackProvider = Provider<RackState>((ref) {
  final device = readSetting(ref, microphoneSetting);
  final sample = ref.watch(voiceSamplesProvider)[device];
  final voice = ref.watch(micVoicesProvider)[device];
  final noise = ref.watch(noiseSamplesProvider).containsKey(device);
  final gain = readSetting(ref, micGainSetting);
  final level = readSetting(ref, autoGainSetting) ? _usualVoice : (voice?.normal ?? _usualVoice) + gain;
  final presets = <RackPreset, RackValues>{
    for (final p in FactoryPreset.values)
      ReadyPreset(p): factoryValues(p, level: level, voice: voice, sample: sample, noise: noise),
    for (final MapEntry(key: name, :value) in ref.watch(ownPresetsProvider).entries) OwnPreset(name): value,
  };
  final now = _heard(rackNow(<T extends Object>(s) => readSetting(ref, s)));
  // An own one comes first: it has been saved under this name on purpose.
  final same = [
    for (final e in presets.entries)
      if (_heard(e.value) == now) e.key,
  ];
  return RackState(
    presets: presets,
    current: same.whereType<OwnPreset>().firstOrNull ?? same.firstOrNull,
    sample: sample,
  );
});

/// The rack with these values; it is turned on.
void loadRack(WidgetRef ref, RackValues values) {
  final store = ref.read(settingsProvider.notifier);
  values.forEach(store.set);
  store.set(voiceRackSetting, true);
}

/// Turn the rack on or off. The first time it starts with a preset: an empty rack
/// would not change anything.
void switchRack(WidgetRef ref, {required bool on}) {
  final store = ref.read(settingsProvider.notifier);
  final modules = rackModules.any((m) => m.on != micLowCutSetting && store.valueOf(m.on));
  if (on && !modules) {
    loadRack(ref, ref.read(rackProvider).presets[const ReadyPreset(FactoryPreset.natural)]!);
  }
  store.set(voiceRackSetting, on);
}

/// Whether a module works now. The low cut does not depend on the rack.
bool moduleOn(T Function<T extends Object>(Setting<T>) read, RackModule module) =>
    read(module.on) && (module.on == micLowCutSetting || read(voiceRackSetting));

/// Turn one module on or off. While the rack is off its modules are off, so the first one turned on
/// turns the rack on and works alone.
void switchModule(WidgetRef ref, RackModule module) {
  final store = ref.read(settingsProvider.notifier);
  if (module.on == micLowCutSetting || store.valueOf(voiceRackSetting)) {
    return store.set(module.on, !store.valueOf(module.on));
  }
  for (final m in rackModules) {
    if (m.on != micLowCutSetting) store.set(m.on, m == module);
  }
  store.set(voiceRackSetting, true);
}

/// Two versions of the rack to compare: A and B. The one that is not heard waits
/// here while the app runs.
class RackCompare extends Notifier<({bool second, RackValues? other})> {
  @override
  ({bool second, RackValues? other}) build() => (second: false, other: null);

  /// The first time B is a copy of A.
  RackValues swap({required bool second}) {
    final now = rackNow(ref.read(settingsProvider.notifier).valueOf);
    if (second == state.second) return now;
    final next = state.other ?? now;
    state = (second: second, other: now);
    return next;
  }
}

final rackCompareProvider = NotifierProvider<RackCompare, ({bool second, RackValues? other})>(RackCompare.new);

/// Whether the voice sample is playing: over and over, processed the way the
/// microphone is, so every change is heard at once.
class SamplePlayer extends Notifier<bool> {
  Timer? _watch;

  @override
  bool build() {
    final mic = ref.read(microphoneProvider);
    ref.onDispose(() {
      _watch?.cancel();
      if (mic.supported) mic.sampleStop();
    });
    // Either the sample or the own voice is heard.
    ref.listen(micListeningProvider, (_, how) {
      if (how != MicListen.off) stop();
    });
    return false;
  }

  Future<void> play() async {
    if (state) return;
    state = true;
    final mic = ref.read(microphoneProvider);
    final store = ref.read(settingsProvider.notifier);
    final sample = ref.read(voiceSamplesProvider)[store.valueOf(microphoneSetting)];
    ref.read(micListeningProvider.notifier).set(MicListen.off);
    try {
      if (sample == null) throw StateError('no sample');
      final path = await ref.read(voiceSamplesProvider.notifier).pathOf(sample);
      await mic.samplePlay(path, speaker: store.valueOf(speakerSetting));
    } catch (_) {
      if (ref.mounted) state = false;
      rethrow;
    }
    if (!ref.mounted || !state) return mic.sampleStop();
    _watch = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mic.samplePosition() == null) stop();
    });
  }

  void stop() {
    _watch?.cancel();
    if (!state) return;
    ref.read(microphoneProvider).sampleStop();
    state = false;
  }
}

final samplePlayerProvider = NotifierProvider.autoDispose<SamplePlayer, bool>(SamplePlayer.new);
