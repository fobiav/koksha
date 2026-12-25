import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/mic_calibration.dart';
import '../../../core/calls/microphone.dart';
import '../../../core/calls/voice_rack.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'mic_calibration.dart';
import 'mic_equalizer.dart';
import 'mic_noise.dart';

/// Voice processing the way sound editors do it: presets, two versions to
/// compare, modules with knobs and meters. The modules are at hand, the presets and
/// the calibration are folded.
class VoiceRack extends ConsumerStatefulWidget {
  const VoiceRack({super.key});

  @override
  ConsumerState<VoiceRack> createState() => _VoiceRackState();
}

class _VoiceRackState extends ConsumerState<VoiceRack> {
  bool _presets = false;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCheckbox(
          value: watchSetting(ref, voiceRackSetting),
          label: voiceRackSetting.title(l),
          description: voiceRackSetting.description!(l),
          onChanged: (v) => switchRack(ref, on: v),
        ),
        const _Levels(),
        const SizedBox(height: 8),
        const _Modules(),
        const SizedBox(height: 4),
        const _Sample(),
        const SizedBox(height: 8),
        AppFold(
          title: l.rackTitle,
          open: _presets,
          onToggle: () => setState(() => _presets = !_presets),
          children: [
            if (_presets) ...const [_Presets(), SizedBox(height: 12), MicCalibrationButton()],
          ],
        ),
      ],
    );
  }
}

/// Choosing, saving and deleting presets, and the A/B comparison.
class _Presets extends ConsumerWidget {
  const _Presets();

  static String _name(RackPreset? p, L10n l, {bool on = true}) => switch (p) {
    ReadyPreset(:final preset) => switch (preset) {
      FactoryPreset.clean => l.rackPresetClean,
      FactoryPreset.natural => l.micPresetNatural,
      FactoryPreset.even => l.micPresetEven,
      FactoryPreset.studio => l.micPresetStudio,
      FactoryPreset.noisy => l.micPresetNoisy,
    },
    OwnPreset(:final name) => name,
    null => on ? l.rackPresetChanged : l.rackPresetNone,
  };

  Future<void> _save(BuildContext context, WidgetRef ref, String suggested) async {
    final l = L10n.of(context);
    final name = TextEditingController(text: suggested);
    final ok = await showAppDialog<bool>(
      context,
      title: l.rackPresetSave,
      owned: [name],
      content: (ctx) => AppTextField(
        controller: name,
        label: l.rackPresetName,
        autofocus: true,
        maxLength: 40,
        onSubmitted: (_) => Navigator.of(ctx).pop(true),
      ),
      actions: (ctx) => [
        AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
        AppButton(label: l.rackSave, variant: AppButtonVariant.primary, onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    );
    final text = name.text.trim();
    if (ok == true && text.isNotEmpty) ref.read(ownPresetsProvider.notifier).keep(text);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final rack = ref.watch(rackProvider);
    final second = ref.watch(rackCompareProvider).second;
    final on = watchSetting(ref, voiceRackSetting);
    final current = on ? rack.current : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.rackPreset),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: AppSelect<RackPreset?>(
                value: current,
                options: [
                  if (current == null) (null, _name(null, l, on: on)),
                  for (final p in rack.presets.keys) (p, _name(p, l)),
                ],
                onChanged: (p) => p == null ? null : loadRack(ref, rack.presets[p]!),
              ),
            ),
            const SizedBox(width: 8),
            AppIconButton(
              icon: AppIcons.save,
              tooltip: l.rackPresetSave,
              onPressed: on ? () => _save(context, ref, current is OwnPreset ? current.name : '') : null,
            ),
            const AppGap.xs(),
            AppIconButton(
              icon: AppIcons.delete,
              tooltip: l.rackPresetDelete,
              onPressed: current is OwnPreset ? () => ref.read(ownPresetsProvider.notifier).remove(current.name) : null,
            ),
            const SizedBox(width: 8),
            AppTooltip(
              message: l.rackCompare,
              child: AppSegmented<bool>(
                segments: const [AppSegment(false, 'A'), AppSegment(true, 'B')],
                value: second,
                onChanged: on ? (v) => loadRack(ref, ref.read(rackCompareProvider.notifier).swap(second: v)) : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The recorded voice to tune by ear without speaking.
class _Sample extends ConsumerStatefulWidget {
  const _Sample();

  @override
  ConsumerState<_Sample> createState() => _SampleState();
}

class _SampleState extends ConsumerState<_Sample> {
  bool _recording = false;
  bool _failed = false;

  Future<void> _record() async {
    ref.read(samplePlayerProvider.notifier).stop();
    setState(() {
      _recording = true;
      _failed = false;
    });
    var ok = false;
    try {
      ok = await ref.read(voiceSamplesProvider.notifier).record();
    } catch (_) {
      // Shown below as "nothing heard".
    }
    if (!mounted) return;
    setState(() {
      _recording = false;
      _failed = !ok;
    });
  }

  Future<void> _play() async {
    try {
      await ref.read(samplePlayerProvider.notifier).play();
    } catch (_) {
      if (mounted) showAppToast(context, L10n.of(context).micSampleBroken);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final sample = ref.watch(rackProvider).sample;
    final playing = ref.watch(samplePlayerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButtons(
          children: [
            if (sample != null)
              AppButton(
                label: playing ? l.micPresetStop : l.rackSamplePlay,
                icon: playing ? AppIcons.pause : AppIcons.play,
                variant: playing ? AppButtonVariant.primary : AppButtonVariant.secondary,
                onPressed: _recording
                    ? null
                    : playing
                    ? ref.read(samplePlayerProvider.notifier).stop
                    : _play,
              ),
            AppButton(
              label: sample == null ? l.micSampleRecord : l.micSampleAgain,
              icon: AppIcons.mic,
              variant: AppButtonVariant.secondary,
              onPressed: _recording ? null : _record,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_recording) ...[
          AppText(l.micSampleRecording),
          const SizedBox(height: 8),
          TweenAnimationBuilder(
            tween: Tween<double>(begin: 0, end: 1),
            duration: VoiceSamples.time,
            builder: (_, value, _) => AppProgress(value: value),
          ),
        ] else if (_failed)
          AppText(l.micCalNothing, style: AppTextStyle.bodyStrong)
        else
          AppText.caption(l.rackSampleNote),
      ],
    );
  }
}

String _decibels(L10n l, double v) => l.decibels(v <= -100 ? '−∞' : v.round().toString());

/// What comes into the rack, what goes out and how much time it takes.
class _Levels extends ConsumerWidget {
  const _Levels();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final delay = ref.read(microphoneProvider).delay(ref.watch(currentMicEffectsProvider));
    Widget level(String name, double db) =>
        AppRackLevel(name: name, level: ((db + 70) / 70).clamp(0, 1), label: _decibels(l, db));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        ValueListenableBuilder(
          valueListenable: ref.watch(micTestProvider).meters,
          builder: (_, m, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [level(l.rackInput, m.input), level(l.rackOutput, m.output)],
          ),
        ),
        AppText.caption(l.rackDelay(l.milliseconds('${delay.inMilliseconds}'))),
      ],
    );
  }
}

/// A knob of a rack setting.
class RackKnob extends ConsumerWidget {
  const RackKnob(this.setting, {super.key});

  final RangeSetting setting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final store = ref.read(settingsProvider.notifier);
    return AppKnob(
      label: setting.title(l),
      value: watchSetting(ref, setting),
      min: setting.min,
      max: setting.max,
      step: setting.step,
      ratio: setting.ratio,
      format: (v) => setting.format(l, v),
      onChanged: (v) => store.set(setting, v),
      onReset: () => store.set(setting, setting.defaultValue),
    );
  }
}

class _Modules extends ConsumerStatefulWidget {
  const _Modules();

  @override
  ConsumerState<_Modules> createState() => _ModulesState();
}

class _ModulesState extends ConsumerState<_Modules> {
  /// The open modules.
  final _open = <RackModule>{};

  static double Function(VoiceMeters m)? _reduction(RackModule m) => switch (m.on) {
    final s when identical(s, micGateSetting) => (m) => m.gate,
    final s when identical(s, micDeessSetting) => (m) => m.deess,
    final s when identical(s, micCompressorSetting) => (m) => m.compressor,
    final s when identical(s, micLimiterSetting) => (m) => m.limiter,
    _ => null,
  };

  Widget _body(RackModule m) => switch (m.on) {
    final s when identical(s, micDenoiseSetting) => const MicNoiseRow(),
    final s when identical(s, micEqSetting) => const MicEqualizer(),
    final s when identical(s, micCompressorSetting) => _Compressor(m),
    _ => _Knobs(m),
  };

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final meters = ref.watch(micTestProvider).meters;
    bool on(RackModule m) => moduleOn(<T extends Object>(s) => watchSetting(ref, s), m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in rackModules)
          AppRackModule(
            title: m.on.title(l),
            note: m.on.description!(l),
            on: on(m),
            switchTooltip: on(m) ? l.rackModuleOff : l.rackModuleOn,
            offLabel: l.rackModuleIsOff,
            onSwitch: () => switchModule(ref, m),
            open: _open.contains(m),
            onToggle: () => setState(() => _open.contains(m) ? _open.remove(m) : _open.add(m)),
            meter: switch (_reduction(m)) {
              final of? => ValueListenableBuilder(
                valueListenable: meters,
                builder: (_, now, _) => AppReductionMeter(reduction: of(now), label: _decibels(l, of(now))),
              ),
              null => null,
            },
            child: _body(m),
          ),
      ],
    );
  }
}

/// The knobs of a module and, for the low cut, its steepness.
class _Knobs extends ConsumerWidget {
  const _Knobs(this.module);

  final RackModule module;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 12,
          children: [for (final s in module.values.whereType<RangeSetting>()) RackKnob(s)],
        ),
        for (final s in module.values.whereType<ChoiceSetting<Object>>()) ...[
          const SizedBox(height: 8),
          AppText.section(s.title(l)),
          const SizedBox(height: 8),
          AppSelect<Object>(
            value: watchSetting(ref, s),
            options: [for (final o in s.options) (o.value, o.label(l))],
            onChanged: (v) => ref.read(settingsProvider.notifier).set(s, v),
          ),
        ],
      ],
    );
  }
}

/// The compressor: its curve with the sound on it and the knobs.
class _Compressor extends ConsumerStatefulWidget {
  const _Compressor(this.module);

  final RackModule module;

  @override
  ConsumerState<_Compressor> createState() => _CompressorState();
}

class _CompressorState extends ConsumerState<_Compressor> {
  final _input = ValueNotifier<double>(-120);
  late final ValueListenable<VoiceMeters> _meters = ref.read(micTestProvider).meters;

  void _follow() => _input.value = _meters.value.compressorInput;

  @override
  void initState() {
    super.initState();
    _follow();
    _meters.addListener(_follow);
  }

  @override
  void dispose() {
    _meters.removeListener(_follow);
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final values = compressorOf(<T extends Object>(s) => watchSetting(ref, s));
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppCompressorGraph(
          curve: ref.read(microphoneProvider).compressorCurve(values, AppCompressorGraph.levels),
          threshold: values.threshold,
          input: _input,
        ),
        SizedBox(width: AppKnob.width * 3 + 20, child: _Knobs(widget.module)),
      ],
    );
  }
}
