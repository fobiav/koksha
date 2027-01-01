import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/settings/setting.dart';
import '../../../core/speech.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'settings_list.dart';

/// "Voice messages" in the settings of the app: their text and what it needs.
class VoiceMessagesPanel extends ConsumerWidget {
  const VoiceMessagesPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final model = ref.watch(speechProvider);
    final size = formatSize(ref.watch(speechCoreProvider).size, l);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(SettingsSection.voiceMessages.label(l)),
        const AppGap.s(),
        const SettingsList(SettingsSection.voiceMessages),
        AppSettingRow(
          small: true,
          title: l.speechTitle,
          description: switch (model) {
            SpeechModel(:final done?) => l.speechDownloading(formatSize(done, l), size),
            SpeechModel(ready: true) => l.speechHere(size),
            _ => l.speechLater(size),
          },
          control: AppButton(
            label: l.deleteAction,
            variant: AppButtonVariant.ghost,
            onPressed: model.ready ? () => _remove(context, ref) : null,
          ),
        ),
        const AppGap.s(),
        AppText.caption(l.speechNote),
      ],
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(speechProvider.notifier).remove();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}
