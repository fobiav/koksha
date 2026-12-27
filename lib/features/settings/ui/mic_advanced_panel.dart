import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/microphone.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'settings_list.dart';

/// Settings of the "Advanced microphone settings" extension: the ones of the old processing. They
/// work whether it is on or not, it only shows them.
class MicAdvancedPanel extends ConsumerWidget {
  const MicAdvancedPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.voiceForBoth),
        const AppGap.s(),
        SettingsList.only([echoCancellationSetting]),
        const AppGap.m(),
        AppText.section(l.voiceForLegacy),
        const AppGap.s(),
        if (ref.watch(newVoiceOnProvider)) ...[
          AppText.caption(l.voiceLegacyIdle),
          const AppGap.s(),
          AppButtons(
            children: [
              AppButton(
                label: l.voiceLegacyOn,
                onPressed: () => ref.read(settingsProvider.notifier).set(voiceVersionSetting, VoiceVersion.legacy),
              ),
            ],
          ),
          const AppGap.s(),
        ],
        SettingsList.only([
          autoGainSetting,
          noiseSuppressionSetting,
          micClicksSetting,
          highPassSetting,
          micLowCutSetting,
          micGainSetting,
          voiceRackSetting,
        ]),
      ],
    );
  }
}
