import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/microphone.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_request.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'mic_test_panel.dart';
import 'settings_list.dart';

/// "Voice and microphone": which processing works, the test of the microphone, the devices and
/// what the processing does. Where the app does not process the voice itself these are ordinary
/// settings.
class VoicePage extends ConsumerWidget {
  const VoicePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(microphoneProvider).supported) return const SettingsList(SettingsSection.calls);
    final l = L10n.of(context);
    final fresh = ref.watch(newVoiceOnProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Choice(voiceVersionSetting, note: fresh ? l.voiceNewNote : l.voiceLegacyNote),
        const AppGap.l(),
        const MicTestPanel(),
        SettingsList.only([microphoneSetting, speakerSetting, callVolumeSetting]),
        const AppGap.s(),
        if (fresh) const _Level() else const _Former(),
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

/// How much the new processing does and what can be changed in it.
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
      VoiceState.broken => l.voiceBroken,
      VoiceState.slow => l.voiceSlow,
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

/// Where the settings of the old processing are.
class _Former extends ConsumerWidget {
  const _Former();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final shown = ref.watch(extensionsProvider).item(microphoneExtension)?.enabled ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.voiceFormer),
        const AppGap.s(),
        AppText.caption(shown ? l.voiceMovedOn : l.voiceMoved),
        const AppGap.s(),
        AppButtons(
          children: [
            AppButton(
              label: l.voiceFormerOpen,
              icon: AppIcons.extension,
              onPressed: () {
                ref.read(extensionRequestProvider.notifier).open(microphoneExtension);
                AppNavPanel.go(context, 'extensions');
              },
            ),
          ],
        ),
      ],
    );
  }
}
