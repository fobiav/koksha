// Ready-made microphone processing: the person records a sample of the voice once
// and chooses by ear. A preset is nothing but values of ordinary settings.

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

enum MicPreset {
  /// Nothing but protection from overload.
  plain,

  /// The voice as it is, only at the right volume.
  natural,

  /// A whisper and a shout are heard alike.
  even,

  /// Dense and warm, like a radio host.
  studio,

  /// A loud room, a mechanical keyboard.
  noisy;

  static const recommended = even;
}

/// Everything a preset decides. The manual gain is not here: it belongs to the
/// microphone, not to the taste.
final List<Setting<Object>> _tuned = [
  micAutoSetting,
  micThresholdSetting,
  autoGainSetting,
  noiseSuppressionSetting,
  micClicksSetting,
  micDenoiseSetting,
  micDenoiseAmountSetting,
  highPassSetting,
  highPassHzSetting,
  highPassSlopeSetting,
  micEqSetting,
  micEqPointsSetting,
  micCompressSetting,
  micDeessSetting,
  micLimiterSetting,
  micLimiterLevelSetting,
  micLimiterReleaseSetting,
];

typedef MicValues = Map<Setting<Object>, Object>;

T _valueIn<T extends Object>(MicValues values, Setting<T> s) => (values[s] ?? s.defaultValue) as T;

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

/// The values of a preset for a microphone: its own voice and noise matter.
MicValues micPresetValues(MicPreset preset, {MicVoice? voice, VoiceSample? sample, bool noise = false}) {
  final tone = sample?.tone ?? const <EqPoint>[];
  final own = switch (preset) {
    MicPreset.plain => <Setting<Object>, Object>{
      autoGainSetting: false,
      noiseSuppressionSetting: false,
      highPassSetting: false,
      micEqSetting: false,
      micLimiterLevelSetting: -1.0,
    },
    MicPreset.natural => {highPassHzSetting: 80.0, micEqSetting: false, micCompressSetting: 2.0},
    MicPreset.even => {
      micEqSetting: tone.isNotEmpty,
      micEqPointsSetting: tone,
      micCompressSetting: 5.0,
      micDeessSetting: 3.0,
    },
    MicPreset.studio => {
      highPassHzSetting: 90.0,
      highPassSlopeSetting: 24,
      micEqPointsSetting: _withTone(tone, const [EqPoint(125, 2.5), EqPoint(4000, 2), EqPoint(8000, 2)]),
      micCompressSetting: 7.0,
      micDeessSetting: 6.0,
      micLimiterLevelSetting: -2.0,
    },
    MicPreset.noisy => {
      micClicksSetting: true,
      micDenoiseSetting: noise,
      highPassHzSetting: 120.0,
      highPassSlopeSetting: 24,
      micEqSetting: false,
      micCompressSetting: 3.0,
      // Quieter than the whisper is not a voice; without a measurement the
      // threshold would be a guess.
      if (voice?.whisper case final whisper?) ...{
        micAutoSetting: false,
        micThresholdSetting: (whisper - 4).roundToDouble().clamp(micThresholdSetting.min, micThresholdSetting.max),
      },
    },
  };
  return {for (final s in _tuned) s: own[s] ?? s.defaultValue};
}

/// Equal to the ear: what is turned off may be set to anything.
String _heard(MicValues v) => [
  for (final s in _tuned)
    if (!switch (s) {
      _ when identical(s, micThresholdSetting) => _valueIn(v, micAutoSetting),
      _ when identical(s, micDenoiseAmountSetting) => !_valueIn(v, micDenoiseSetting),
      _ when identical(s, highPassHzSetting) || identical(s, highPassSlopeSetting) => !_valueIn(v, highPassSetting),
      _ when identical(s, micEqPointsSetting) => !_valueIn(v, micEqSetting),
      _ when identical(s, micEqSetting) => _valueIn(v, micEqPointsSetting).isEmpty,
      _ when identical(s, micLimiterLevelSetting) || identical(s, micLimiterReleaseSetting) => !_valueIn(
        v,
        micLimiterSetting,
      ),
      _ => false,
    })
      '${s.key}=${s.encode(v[s]!)}',
].join(';');

/// Presets for the chosen microphone and what is set now.
class MicTuning {
  const MicTuning({required this.presets, required this.current, required this.own, required this.sample});

  final Map<MicPreset, MicValues> presets;

  /// `null`: tuned by hand.
  final MicPreset? current;

  /// The person's own tuning: what is set now or was set before a preset.
  final MicValues? own;
  final VoiceSample? sample;
}

/// The tuning by hand a preset has replaced: one press away, not lost.
class _OwnTuning extends Notifier<MicValues?> {
  static const key = 'calls.mic_own_tuning';

  @override
  MicValues? build() {
    try {
      final raw = jsonDecode(ref.watch(settingsBackendProvider).load()[key]!) as Map<String, dynamic>;
      return {for (final s in _tuned) s: s.decode(raw[s.key] as String? ?? '') ?? s.defaultValue};
    } catch (_) {
      return null;
    }
  }

  void keep(MicValues values) {
    state = values;
    final raw = {for (final MapEntry(key: s, :value) in values.entries) s.key: s.encode(value)};
    unawaited(ref.read(settingsBackendProvider).save(key, jsonEncode(raw)));
  }
}

final _ownTuningProvider = NotifierProvider<_OwnTuning, MicValues?>(_OwnTuning.new);

final micTuningProvider = Provider<MicTuning>((ref) {
  final device = readSetting(ref, microphoneSetting);
  final sample = ref.watch(voiceSamplesProvider)[device];
  final voice = ref.watch(micVoicesProvider)[device];
  final noise = ref.watch(noiseSamplesProvider).containsKey(device);
  final presets = {for (final p in MicPreset.values) p: micPresetValues(p, voice: voice, sample: sample, noise: noise)};
  final now = {for (final s in _tuned) s: readSetting(ref, s)};
  final current = presets.entries.where((e) => _heard(e.value) == _heard(now)).firstOrNull?.key;
  return MicTuning(
    presets: presets,
    current: current,
    own: current == null ? now : ref.watch(_ownTuningProvider),
    sample: sample,
  );
});

/// Use a preset (`null`: the own tuning).
void applyMicPreset(WidgetRef ref, MicPreset? preset) {
  final tuning = ref.read(micTuningProvider);
  final values = preset == null ? tuning.own : tuning.presets[preset];
  if (values == null || preset == tuning.current) return;
  if (tuning.current == null) ref.read(_ownTuningProvider.notifier).keep(tuning.own!);
  final store = ref.read(settingsProvider.notifier);
  values.forEach(store.set);
}

/// The effects a tuning gives with the chosen microphone.
MicEffects micEffectsWith(WidgetRef ref, MicValues values) {
  final store = ref.read(settingsProvider.notifier);
  final device = store.valueOf(microphoneSetting);
  return micEffectsOf(
    <T extends Object>(s) => values.containsKey(s) ? _valueIn(values, s) : store.valueOf(s),
    noise: ref.read(noiseSamplesProvider)[device],
    voice: ref.read(micVoicesProvider)[device],
  );
}

/// What is being listened to: a preset, the settings as they are now
/// (`preset == null`) or nothing.
typedef Playing = ({MicPreset? preset});

class SamplePlayer extends Notifier<Playing?> {
  Timer? _watch;

  @override
  Playing? build() {
    final mic = ref.read(microphoneProvider);
    ref.onDispose(() {
      _watch?.cancel();
      if (!mic.supported) return;
      mic
        ..sampleStop()
        ..preview(null);
    });
    return null;
  }

  /// [effects] `null`: as the microphone is set, and changes are heard at once.
  Future<void> play(MicPreset? preset, MicEffects? effects) async {
    final mic = ref.read(microphoneProvider)..preview(effects);
    final going = state != null;
    state = (preset: preset);
    if (going) return;
    final store = ref.read(settingsProvider.notifier);
    final sample = ref.read(voiceSamplesProvider)[store.valueOf(microphoneSetting)];
    ref.read(micListeningProvider.notifier).set(false);
    try {
      if (sample == null) throw StateError('no sample');
      final path = await ref.read(voiceSamplesProvider.notifier).pathOf(sample);
      await mic.samplePlay(path, speaker: store.valueOf(speakerSetting));
    } catch (_) {
      if (ref.mounted) state = null;
      rethrow;
    }
    if (!ref.mounted || state == null) return mic.sampleStop();
    _watch = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mic.samplePosition() == null) stop();
    });
  }

  void stop() {
    _watch?.cancel();
    if (state == null) return;
    ref.read(microphoneProvider)
      ..sampleStop()
      ..preview(null);
    state = null;
  }
}

final samplePlayerProvider = NotifierProvider.autoDispose<SamplePlayer, Playing?>(SamplePlayer.new);
