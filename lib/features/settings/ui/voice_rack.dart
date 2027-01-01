import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/mic_calibration.dart';
import '../../../core/calls/microphone.dart';
import '../../../core/calls/voice_rack.dart';
import '../../../core/errors.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/storage/downloads.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/ui/saved_toast.dart';
import 'mic_calibration.dart';
import 'mic_equalizer.dart';
import 'mic_noise.dart';

/// Voice processing the way sound editors do it: presets, two versions to compare, modules in any order
/// with knobs and meters.
class VoiceRack extends StatelessWidget {
  const VoiceRack({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppStatus(tone: AppStatusTone.info, text: l.rackOwn),
        const AppGap.m(),
        const _Presets(),
        const AppGap.m(),
        const _Levels(),
        const AppGap.m(),
        const _Modules(),
        const _Sample(),
      ],
    );
  }
}

/// Choosing, saving and deleting presets, and the A/B comparison.
class _Presets extends ConsumerWidget {
  const _Presets();

  static String _name(RackPreset? p, L10n l) => switch (p) {
    ReadyPreset(:final preset) => switch (preset) {
      FactoryPreset.clean => l.rackPresetClean,
      FactoryPreset.natural => l.micPresetNatural,
      FactoryPreset.even => l.micPresetEven,
      FactoryPreset.studio => l.micPresetStudio,
      FactoryPreset.noisy => l.micPresetNoisy,
    },
    OwnPreset(:final name) => name,
    null => l.rackPresetChanged,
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
        maxLength: OwnPresets.maxName,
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

  Future<void> _export(BuildContext context, WidgetRef ref, String name) async {
    try {
      final file = await freeDownload(safeFileName('$name.json'));
      await file.writeAsString(ref.read(ownPresetsProvider.notifier).export(name));
      if (context.mounted) showSavedToast(context, file.path);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    /// A preset takes two or three.
    const most = 64 * 1024;
    final l = L10n.of(context);
    try {
      final file = (await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['json'])).firstOrNull;
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final presets = ref.read(ownPresetsProvider.notifier);
      final name = bytes.length > most ? null : presets.load(utf8.decode(bytes, allowMalformed: true));
      if (name != null) loadRack(ref, ref.read(ownPresetsProvider)[name]!);
      if (context.mounted) showAppToast(context, name == null ? l.rackImportBroken : l.rackImported(name));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final rack = ref.watch(rackProvider);
    final second = ref.watch(rackCompareProvider).second;
    final current = rack.current;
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
                  if (current == null) (null, _name(null, l)),
                  for (final p in rack.presets.keys) (p, _name(p, l)),
                ],
                onChanged: (p) => p == null ? null : loadRack(ref, rack.presets[p]!),
              ),
            ),
            const SizedBox(width: 8),
            AppIconButton(
              icon: AppIcons.save,
              tooltip: l.rackPresetSave,
              onPressed: () => _save(context, ref, current is OwnPreset ? current.name : ''),
            ),
            const AppGap.xs(),
            AppIconButton(
              icon: AppIcons.delete,
              tooltip: l.rackPresetDelete,
              onPressed: current is OwnPreset ? () => ref.read(ownPresetsProvider.notifier).remove(current.name) : null,
            ),
            const AppGap.xs(),
            AppIconButton(
              icon: AppIcons.download,
              tooltip: l.rackExport,
              onPressed: () => _export(context, ref, _name(current, l)),
            ),
            const AppGap.xs(),
            AppIconButton(icon: AppIcons.upload, tooltip: l.rackImport, onPressed: () => _import(context, ref)),
            const SizedBox(width: 8),
            AppTooltip(
              message: l.rackCompare,
              child: AppSegmented<bool>(
                segments: const [AppSegment(false, 'A'), AppSegment(true, 'B')],
                value: second,
                onChanged: (v) => loadRack(ref, ref.read(rackCompareProvider.notifier).swap(second: v)),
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

  Widget? _body(RackModule m) => switch (m.on) {
    null => const _Cleaning(),
    final s when identical(s, micDenoiseSetting) => const MicNoiseRow(),
    final s when identical(s, micEqSetting) => const MicEqualizer(),
    final s when identical(s, micCompressorSetting) => _Compressor(m),
    _ when m.values.isEmpty => null,
    _ => _Knobs(m),
  };

  Widget _module(RackModule m, L10n l, {AppRackGrip? grip}) {
    final store = ref.read(settingsProvider.notifier);
    final on = switch (m.on) {
      final s? => watchSetting(ref, s),
      null => true,
    };
    return AppRackModule(
      key: ObjectKey(m),
      grip: grip,
      title: m.on?.title(l) ?? l.rackCleaning,
      note: m.on?.description!(l) ?? l.rackCleaningNote,
      on: on,
      switchTooltip: on ? l.rackModuleOff : l.rackModuleOn,
      offLabel: l.rackModuleIsOff,
      onSwitch: switch (m.on) {
        final s? => () => store.set(s, !on),
        null => null,
      },
      open: _open.contains(m),
      onToggle: () => setState(() => _open.contains(m) ? _open.remove(m) : _open.add(m)),
      meter: switch (_reduction(m)) {
        final of? => ValueListenableBuilder(
          valueListenable: ref.watch(micTestProvider).meters,
          builder: (_, now, _) => AppReductionMeter(reduction: of(now), label: _decibels(l, of(now))),
        ),
        null => null,
      },
      child: _body(m),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final store = ref.read(settingsProvider.notifier);
    final order = watchSetting(ref, micOrderSetting);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.rackOrder),
        const AppGap.s(),
        _module(rackFirst, l),
        AppRackOrder(
          onMove: (from, to) {
            final next = [...order];
            next.insert(to, next.removeAt(from));
            store.set(micOrderSetting, next);
          },
          children: [
            for (final (i, m) in order.indexed)
              _module(rackModules[m]!, l, grip: m == MicModule.voice ? null : AppRackGrip(i, tooltip: l.rackMove)),
          ],
        ),
        _module(rackLast, l),
        AppText.caption(l.rackOrderNote),
        const AppGap.s(),
        if (!listEquals(order, micOrderSetting.defaultValue)) ...[
          AppButtons(
            children: [
              AppButton(
                label: l.rackOrderReset,
                icon: AppIcons.undo,
                onPressed: () => store.set(micOrderSetting, micOrderSetting.defaultValue),
              ),
            ],
          ),
          const AppGap.s(),
        ],
      ],
    );
  }
}

/// Noise, clicks and the volume: for each of them the new way, the former one or neither.
class _Cleaning extends ConsumerWidget {
  const _Cleaning();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final store = ref.read(settingsProvider.notifier);
    Widget pick<T extends Object>(
      String title,
      List<(T, String)> options,
      T now,
      ValueChanged<T> set, {
      String? note,
    }) => AppSettingRow(
      title: title,
      description: note,
      small: true,
      control: AppSegmented<T>(
        small: true,
        segments: [for (final (value, label) in options) AppSegment(value, label)],
        value: now,
        onChanged: set,
      ),
    );
    Widget way(ChoiceSetting<MicWay> s, {String? note}) => pick(
      s.title(l),
      [for (final o in s.options) (o.value, o.label(l))],
      watchSetting(ref, s),
      (v) => store.set(s, v),
      note: note,
    );
    final network = watchSetting(ref, micNoiseWaySetting) == MicWay.fresh;
    final gain = watchSetting(ref, micGainWaySetting);
    final cut = watchSetting(ref, micLowCutSetting);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        way(micNoiseWaySetting, note: network && watchSetting(ref, micDenoiseSetting) ? l.rackTwoNoises : null),
        way(
          micClicksWaySetting,
          note: !network && watchSetting(ref, micClicksWaySetting) == MicWay.fresh ? l.rackClicksNeedNetwork : null,
        ),
        way(micGainWaySetting),
        pick<int>(
          micLowCutSetting.title(l),
          [(0, l.rackModuleIsOff), for (final o in micLowCutSlopeSetting.options) (o.value, o.label(l))],
          cut ? watchSetting(ref, micLowCutSlopeSetting) : 0,
          (slope) {
            store.set(micLowCutSetting, slope > 0);
            if (slope > 0) store.set(micLowCutSlopeSetting, slope);
          },
        ),
        const AppGap.m(),
        Wrap(
          spacing: 8,
          runSpacing: 12,
          children: [
            RackKnob(gain == MicWay.off ? micGainSetting : micVolumeSetting),
            if (network) RackKnob(micCleanSetting),
            RackKnob(micEvenSetting),
            if (network) RackKnob(micSilenceSetting),
            if (cut) RackKnob(micLowCutHzSetting),
          ],
        ),
        // It measures the voice for the former automatic volume.
        if (gain == MicWay.former) ...[const AppGap.m(), const MicCalibrationButton()],
      ],
    );
  }
}

class _Knobs extends StatelessWidget {
  const _Knobs(this.module);

  final RackModule module;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 12,
    children: [for (final s in module.values.whereType<RangeSetting>()) RackKnob(s)],
  );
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
