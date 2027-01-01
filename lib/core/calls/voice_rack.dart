// The voice rack: modules (noise, gate, equalizer, compressor…) with presets, own
// and ready-made, the way sound editors do it. A preset is nothing but values of
// ordinary settings.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show EqPoint;
import '../messaging/messaging.dart' show dataDirProvider;
import '../settings/setting.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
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

/// A module of the rack: its switch and its numbers.
class RackModule {
  const RackModule(this.on, this.values);

  /// `null`: the block with the cleaning, where every part has its own.
  final ToggleSetting? on;
  final List<Setting<Object>> values;
}

/// Always the first and always the last.
final rackFirst = RackModule(micDeclipSetting, const []);
final rackLast = RackModule(micLimiterSetting, [micLimiterLevelSetting, micLimiterReleaseSetting]);

/// Those that can be moved (the block itself is moved by moving the others around it).
final Map<MicModule, RackModule> rackModules = {
  MicModule.noise: RackModule(micDenoiseSetting, [micDenoiseAmountSetting]),
  MicModule.eq: RackModule(micEqSetting, [micEqPointsSetting]),
  MicModule.voice: RackModule(null, [
    micNoiseWaySetting,
    micClicksWaySetting,
    micGainWaySetting,
    micVolumeSetting,
    micGainSetting,
    micCleanSetting,
    micEvenSetting,
    micSilenceSetting,
    micLowCutSetting,
    micLowCutHzSetting,
    micLowCutSlopeSetting,
  ]),
  MicModule.gate: RackModule(micGateSetting, [
    micThresholdSetting,
    micGateReduceSetting,
    micGateHoldSetting,
    micGateReleaseSetting,
  ]),
  MicModule.deesser: RackModule(micDeessSetting, [micDeessHzSetting, micDeessReduceSetting]),
  MicModule.compressor: RackModule(micCompressorSetting, [
    micCompressorThresholdSetting,
    micCompressorRatioSetting,
    micCompressorAttackSetting,
    micCompressorReleaseSetting,
    micCompressorKneeSetting,
    micCompressorMakeupSetting,
  ]),
};

final List<RackModule> _all = [rackFirst, ...rackModules.values, rackLast];

/// Everything a preset decides.
final List<Setting<Object>> _tuned = [
  micOrderSetting,
  for (final m in _all) ...[?m.on, ...m.values],
];

typedef RackValues = Map<Setting<Object>, Object>;

T _valueIn<T extends Object>(RackValues values, Setting<T> s) => (values[s] ?? s.defaultValue) as T;

/// Presets that come with the app.
enum FactoryPreset {
  /// Nothing but the limiter: a clean start for own tuning.
  clean,

  /// The voice as it is, slightly evened out.
  natural,

  /// A whisper and a shout are heard alike.
  even,

  /// Dense and warm, like a radio host.
  studio,

  /// A loud room: everything that is not a voice is taken out.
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

/// The values of a ready-made preset. [volume] is the one the voice is brought to, it stays as the
/// person has it; [sample] is of this microphone.
RackValues factoryValues(FactoryPreset preset, {required double volume, VoiceSample? sample}) {
  final tone = sample?.tone ?? const <EqPoint>[];
  RackValues compress(
    double above,
    double ratio, {
    required double attack,
    required double release,
    double makeup = 0,
  }) => {
    micCompressorSetting: true,
    micCompressorThresholdSetting: (volume + above).roundToDouble().clamp(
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
    FactoryPreset.clean => {
      micNoiseWaySetting: MicWay.off,
      micClicksWaySetting: MicWay.off,
      micGainWaySetting: MicWay.off,
      micEvenSetting: 0.0,
      micLowCutSetting: false,
      micDeclipSetting: false,
      ...limit(-1),
    },
    FactoryPreset.natural => {
      micCleanSetting: 12.0,
      micEvenSetting: 20.0,
      ...lowCut(80),
      ...compress(4, 2, attack: 10, release: 150, makeup: 1),
      ...limit(-2),
    },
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
      micCleanSetting: 40.0,
      micSilenceSetting: 100.0,
      ...lowCut(120, 24),
      ...compress(2, 2.5, attack: 8, release: 200, makeup: 2),
      ...limit(-3),
    },
  };
  return {for (final s in _tuned) s: own[s] ?? (identical(s, micVolumeSetting) ? volume : s.defaultValue)};
}

/// What the modules did before they were joined with the neural cleaning: they worked alone, with the
/// gain by the measured voice after the gate. [raw] are the stored settings.
RackValues _formerRack(Map<String, String> raw) => {
  micOrderSetting: const [
    MicModule.noise,
    MicModule.eq,
    MicModule.gate,
    MicModule.voice,
    MicModule.deesser,
    MicModule.compressor,
  ],
  micDeclipSetting: false,
  micNoiseWaySetting: raw[legacyNoiseSetting.key] == '1' ? MicWay.former : MicWay.off,
  micClicksWaySetting: raw[legacyClicksSetting.key] == '1' ? MicWay.former : MicWay.off,
  micGainWaySetting: raw[legacyGainSetting.key] == '0' ? MicWay.off : MicWay.former,
  micVolumeSetting: legacyVolume,
  micEvenSetting: 0.0,
};

/// The first time the rack works: it begins with what the person hears already, so that nothing
/// changes by itself. Lives as long as the app runs.
final rackStartProvider = Provider<void>((ref) {
  const key = 'calls.mic_rack_started';
  if (!ref.watch(micTunedProvider)) return;
  final backend = ref.read(settingsBackendProvider);
  final raw = backend.load();
  if (raw[key] == '1') return;
  // Providers are not changed while they are built.
  unawaited(
    Future(() {
      if (!ref.mounted) return;
      final store = ref.read(settingsProvider.notifier);
      void load(RackValues values) => values.forEach(store.set);
      final modules = [for (final m in _all) ?m.on]..remove(micDeclipSetting);
      final silent = {for (final m in modules) m: false};
      final worked = raw['calls.voice_rack'] == '1';
      if (store.valueOf(voiceVersionSetting) == VoiceVersion.legacy) {
        load({..._formerRack(raw), if (!worked) ...silent});
      } else {
        // Tuned once, but not heard lately: kept as a preset.
        if (worked && modules.any(store.valueOf)) {
          ref.read(ownPresetsProvider.notifier).put('Legacy', {...rackNow(store.valueOf), ..._formerRack(raw)});
        }
        final now = levelCleaning(store.valueOf);
        load({
          ...silent,
          micDeclipSetting: now.declip,
          micNoiseWaySetting: now.noise > 0 ? MicWay.fresh : MicWay.off,
          if (now.noise > 0) micCleanSetting: now.noise,
          micClicksWaySetting: now.clicks ? MicWay.fresh : MicWay.off,
          micGainWaySetting: now.gain ? MicWay.fresh : MicWay.off,
          micVolumeSetting: now.target,
          micEvenSetting: now.even * 100,
          micSilenceSetting: now.silence * 100,
        });
      }
      unawaited(backend.save(key, '1'));
    }),
  );
});

/// Equal to the ear: what is turned off may be set to anything.
String _heard(RackValues v) => [
  micOrderSetting.encode(_valueIn(v, micOrderSetting)),
  for (final m in _all)
    if (m.on == null || _valueIn(v, m.on!))
      for (final s in [?m.on, ...m.values]) '${s.key}=${s.encode(v[s] ?? s.defaultValue)}',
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
    final stored = ref.watch(settingsBackendProvider).load();
    try {
      final raw = jsonDecode(stored[key] ?? '{}') as Map<String, dynamic>;
      return {
        for (final MapEntry(key: name, value: v) in raw.entries)
          name: _decode(v as Map<String, dynamic>, former: _formerRack(stored)),
      };
    } catch (_) {
      return const {};
    }
  }

  /// [former]: for a preset saved before there was an order.
  static RackValues _decode(Map<String, dynamic> raw, {RackValues former = const {}}) {
    final old = !raw.containsKey(micOrderSetting.key);
    Object? given(Setting<Object> s) => switch (raw[s.key]) {
      final String v => s.decode(v),
      _ => null,
    };
    return {for (final s in _tuned) s: given(s) ?? (old ? former[s] : null) ?? s.defaultValue};
  }

  static Map<String, String> _encode(RackValues v) => {
    for (final MapEntry(key: s, :value) in v.entries) s.key: s.encode(value),
  };

  void _save(Map<String, RackValues> presets) {
    state = presets;
    final raw = {for (final MapEntry(key: name, value: v) in presets.entries) name: _encode(v)};
    unawaited(ref.read(settingsBackendProvider).save(key, jsonEncode(raw)));
  }

  /// Keep the rack as it is now; the same name is replaced.
  void keep(String name) => put(name, rackNow(ref.read(settingsProvider.notifier).valueOf));

  void put(String name, RackValues values) => _save({...state, name: values});

  void remove(String name) => _save({...state}..remove(name));

  static const _kind = 'koksha-microphone-preset';

  /// How long a name may be.
  static const maxName = 40;

  /// The rack as it is now, for a file: only the numbers, nothing recorded and no names of devices.
  String export(String name) => const JsonEncoder.withIndent('  ').convert({
    'kind': _kind,
    'version': 1,
    'name': name,
    'settings': _encode(rackNow(ref.read(settingsProvider.notifier).valueOf)),
  });

  /// Adds the preset from a file and gives its name; `null`: it is something else. Every number is
  /// brought within its limits.
  String? load(String file) {
    final Object? raw;
    try {
      raw = jsonDecode(file);
    } on FormatException {
      return null;
    }
    if (raw case {'kind': _kind, 'settings': final Map<String, dynamic> settings}) {
      final given = switch (raw['name']) {
        final String n when n.trim().isNotEmpty => n.trim().characters.take(maxName).toString(),
        _ => 'Koksha',
      };
      var name = given;
      for (var i = 2; state.containsKey(name); i++) {
        name = '$given $i';
      }
      put(name, _decode(settings));
      return name;
    }
    return null;
  }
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
  final volume = readSetting(ref, micVolumeSetting);
  final presets = <RackPreset, RackValues>{
    for (final p in FactoryPreset.values) ReadyPreset(p): factoryValues(p, volume: volume, sample: sample),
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

/// The rack with these values.
void loadRack(WidgetRef ref, RackValues values) => values.forEach(ref.read(settingsProvider.notifier).set);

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
