import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/microphone.dart';
import '../../../core/platform.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'mic_test_panel.dart';
import 'settings_list.dart';
import 'voice_rack.dart';

/// "Voice and microphone": the test of the microphone, the devices and what is done to the voice, or
/// the person's own rack while its extension works. A phone has a page of its own.
class VoicePage extends ConsumerWidget {
  const VoicePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!testsVoice) return const _Phone();
    final tuned = ref.watch(micTunedProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!tuned) ...[const _Version(), const AppGap.m()],
        const MicTestPanel(),
        SettingsList.only([microphoneSetting, speakerSetting, callVolumeSetting, echoCancellationSetting]),
        const AppGap.s(),
        if (!tuned)
          watchSetting(ref, voiceVersionSetting) == VoiceVersion.fresh
              ? const _Level()
              : SettingsList.only([legacyGainSetting, legacyNoiseSetting, legacyClicksSetting, micLowCutSetting])
        else ...[
          if (watchSetting(ref, micNoiseWaySetting) == MicWay.fresh) const _Trouble(),
          const VoiceRack(),
        ],
      ],
    );
  }
}

/// On a phone: the volume and noise, without a test and levels.
class _Phone extends ConsumerWidget {
  const _Phone();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final store = ref.read(settingsProvider.notifier);
    ref.watch(settingsProvider);
    final voice = voiceSwitches[VoiceLevel.usual]!;
    final gain = store.valueOf(voice.gain);
    final noise = store.valueOf(phoneNoiseSetting);
    Widget toggle(ToggleSetting s) => AppSettingRow(
      title: s.title(l),
      description: s.description?.call(l),
      control: AppSwitch(value: store.valueOf(s), onChanged: (v) => store.set(s, v)),
    );
    Widget card(List<Widget> children) => AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsList.only([microphoneSetting, speakerSetting, callVolumeSetting]),
        AppText.section(l.voiceSectionVolume),
        const AppGap.s(),
        card([
          toggle(voice.gain),
          SettingsList.only([voiceVolumeSetting], enabled: gain),
          toggle(voice.declip),
        ]),
        const AppGap.l(),
        AppText.section(phoneNoiseSetting.title(l)),
        const AppGap.s(),
        card([
          AppSegmented<PhoneNoise>(
            expand: true,
            segments: [for (final o in phoneNoiseSetting.options) AppSegment(o.value, o.label(l))],
            value: noise,
            onChanged: (v) => store.set(phoneNoiseSetting, v),
          ),
          const AppGap.s(),
          AppText.caption(switch (noise) {
            PhoneNoise.off => l.phoneNoiseOffNote,
            PhoneNoise.usual => l.phoneNoiseUsualNote,
            PhoneNoise.network => l.phoneNoiseNetworkNote,
          }),
          if (noise == PhoneNoise.network) const _Trouble(),
        ]),
        const AppGap.l(),
        AppText.section(l.videoSound),
        const AppGap.s(),
        card([toggle(echoCancellationSetting)]),
      ],
    );
  }
}

/// Options side by side and what the chosen one means.
class _Choice<T extends Object> extends ConsumerWidget {
  const _Choice(this.setting, {required this.note});

  final ChoiceSetting<T> setting;
  final String note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(setting.title(l)),
        const AppGap.s(),
        AppSegmented<T>(
          expand: true,
          segments: [for (final o in setting.options) AppSegment(o.value, o.label(l))],
          value: watchSetting(ref, setting),
          onChanged: (v) => ref.read(settingsProvider.notifier).set(setting, v),
        ),
        const AppGap.s(),
        AppText.caption(note),
      ],
    );
  }
}

/// The new processing or the one kept as a reserve: small, above everything, without words.
class _Version extends ConsumerWidget {
  const _Version();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppSegmented<VoiceVersion>(
        small: true,
        segments: [for (final o in voiceVersionSetting.options) AppSegment(o.value, o.label(l))],
        value: watchSetting(ref, voiceVersionSetting),
        onChanged: (v) => ref.read(settingsProvider.notifier).set(voiceVersionSetting, v),
      ),
    );
  }
}

/// How much is done to the voice and what can be changed in it.
class _Level extends ConsumerWidget {
  const _Level();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final level = watchSetting(ref, voiceLevelSetting);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Choice(
          voiceLevelSetting,
          note: switch (level) {
            VoiceLevel.none => l.voiceLevelNoneNote,
            VoiceLevel.usual => l.voiceLevelUsualNote,
            VoiceLevel.most => l.voiceLevelMostNote,
          },
        ),
        if (voiceSwitches[level] case final switches?) ...[
          if (watchSetting(ref, switches.noise) != VoiceStrength.off) const _Trouble(),
          const AppGap.m(),
          _Tuning(switches),
        ],
      ],
    );
  }
}

/// Noise removal does not work; said only then.
class _Trouble extends ConsumerWidget {
  const _Trouble();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final text = switch (ref.watch(voiceStateProvider).value) {
      VoiceState.broken => isAndroid ? l.phoneNoiseBroken : l.voiceBroken,
      VoiceState.slow => isAndroid ? l.phoneNoiseSlow : l.voiceSlow,
      _ => null,
    };
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: AppGap.of(context, GapSize.s)),
      child: AppStatus(tone: AppStatusTone.warning, text: text),
    );
  }
}

class _Tuning extends ConsumerWidget {
  const _Tuning(this.switches);

  final VoiceSwitches switches;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final store = ref.read(settingsProvider.notifier);
    ref.watch(settingsProvider);
    final noise = store.valueOf(switches.noise) != VoiceStrength.off;
    final gain = store.valueOf(switches.gain);
    Widget strength(ChoiceSetting<VoiceStrength> s) => AppSettingRow(
      title: s.title(l),
      description: s.description?.call(l),
      small: true,
      control: AppSegmented<VoiceStrength>(
        small: true,
        segments: [for (final o in s.options) AppSegment(o.value, o.label(l))],
        value: store.valueOf(s),
        onChanged: (v) => store.set(s, v),
      ),
    );
    // [works]: whether what it needs is on.
    Widget part(ToggleSetting s, {bool works = true}) => AppCheckbox(
      value: store.valueOf(s),
      label: s.title(l),
      description: works ? s.description!(l) : l.voiceWithNoise,
      onChanged: works ? (v) => store.set(s, v) : null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsList.only([voiceVolumeSetting], enabled: gain),
        if (!gain) ...[AppText.caption(l.voiceVolumeNote), const AppGap.s()],
        strength(switches.noise),
        strength(switches.even),
        part(switches.clicks, works: noise),
        part(switches.declip),
        part(switches.gain),
        if (switches.silence case final s?) part(s, works: noise),
        if (switches.all.any((s) => store.valueOf(s) != s.defaultValue)) ...[
          const AppGap.s(),
          AppButtons(
            children: [
              AppButton(
                label: l.voiceReset,
                icon: AppIcons.undo,
                onPressed: () {
                  for (final s in switches.all) {
                    store.set(s, s.defaultValue);
                  }
                },
              ),
            ],
          ),
        ],
      ],
    );
  }
}
