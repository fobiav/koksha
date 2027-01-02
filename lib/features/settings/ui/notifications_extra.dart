import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/notifications/connection.dart';
import '../../../core/platform.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'muted_panel.dart';

/// Under the settings of notifications: the way to hide the silent one of the phone, and what is
/// muted.
class NotificationsExtra extends ConsumerWidget {
  const NotificationsExtra({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isAndroid && watchSetting(ref, stayConnectedSetting)) ...[
          AppSettingRow(
            title: l.settingHideConnection(l.connectionActive),
            description: l.settingHideConnectionDescription(l.connectionChannel),
            small: true,
            control: AppButton(
              label: l.settingHideConnectionOpen,
              variant: AppButtonVariant.secondary,
              onPressed: () => ref.read(connectionKeeperProvider).openSettings().ignore(),
            ),
          ),
          const AppGap.m(),
        ],
        const MutedPanel(),
      ],
    );
  }
}
