import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/sound/sounds.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// The theme of all sounds.
class SoundThemeRow extends ConsumerWidget {
  const SoundThemeRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          AppText.section(soundThemeSetting.title(l)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in soundThemeSetting.options)
                AppChip(
                  label: o.label(l),
                  selected: watchSetting(ref, soundThemeSetting) == o.value,
                  onTap: () {
                    ref.read(soundSettingsProvider).setTheme(o.value);
                    ref.read(soundPlayerProvider).preview(AppSound.message);
                  },
                ),
            ],
          ),
          AppText.caption(l.soundThemeHint),
        ],
      ),
    );
  }
}

/// One sound: as in the theme, from another one, own or none; "Listen".
class SoundRow extends ConsumerWidget {
  const SoundRow(this.setting, {super.key});

  final SoundSetting setting;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final path = (await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ownSoundTypes,
    )).firstOrNull?.path;
    if (path == null || !context.mounted) return;
    try {
      final ok = await ref.read(soundSettingsProvider).setFile(setting.sound, path);
      if (!context.mounted) return;
      if (!ok) return showAppToast(context, L10n.of(context).soundTooLarge, tone: AppStatusTone.warning);
      ref.read(soundPlayerProvider).preview(setting.sound);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final value = watchSetting(ref, setting);
    final player = ref.read(soundPlayerProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          AppText.section(setting.title(l)),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: AppSelect<SoundChoice?>(
                  value: value,
                  options: [
                    (const SoundAsTheme(), l.soundAsTheme),
                    for (final o in soundThemeSetting.options) (SoundOfTheme(o.value), o.label(l)),
                    (const SoundOff(), l.soundNone),
                    if (value is SoundFile) (value, value.name),
                    (null, l.soundPickFile),
                  ],
                  onChanged: (v) {
                    if (v == null) {
                      _pick(context, ref);
                      return;
                    }
                    ref.read(soundSettingsProvider).set(setting.sound, v);
                    player.preview(setting.sound);
                  },
                ),
              ),
              AppIconButton(
                icon: AppIcons.play,
                tooltip: l.soundListen,
                onPressed: value is SoundOff ? null : () => player.preview(setting.sound),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
