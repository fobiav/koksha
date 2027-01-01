import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/accounts/profile.dart';
import '../../../core/calls/calls.dart' show noRecProvider;
import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../core/settings/setting.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'settings_list.dart';

/// The "Privacy" settings section: what this device shows, then what is shared by all devices of the
/// account.
class PrivacyPanel extends ConsumerWidget {
  const PrivacyPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final session = ref.watch(currentSessionProvider);
    final p = ref.watch(privacyProvider);
    // Until the value arrives from the server, the switch is inactive.
    final profile = ref.watch(myProfileProvider).value;
    final discoverable = ref.watch(discoverableProvider).value;

    Future<void> guard(Future<void> Function() run) async {
      try {
        await run();
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsList(SettingsSection.privacy),
        if (p != null) ...[
          AppCheckbox(
            value: p.receipts,
            label: l.privacyReceipts,
            description: l.privacyReceiptsDescription,
            onChanged: (v) => guard(() => savePrivacy(ref, receipts: v)),
          ),
          AppCheckbox(
            value: ref.watch(noRecProvider),
            label: l.privacyNoRec,
            description: l.privacyNoRecDescription,
            onChanged: (v) => guard(() => ref.read(noRecProvider.notifier).set(v)),
          ),
        ],
        AppCheckbox(
          value: discoverable ?? false,
          label: l.profileDiscoverable,
          description: l.profileDiscoverableDescription,
          onChanged: discoverable == null || session == null
              ? null
              : (on) async {
                  await guard(() => ref.read(discoverableFnsProvider).write(session, on));
                  ref.invalidate(discoverableProvider);
                },
        ),
        AppCheckbox(
          value: profile?.hideCommon ?? false,
          label: l.privacyHideCommon,
          description: l.privacyHideCommonDescription,
          onChanged: profile == null ? null : (v) => guard(() => ref.read(myProfileProvider.notifier).setHideCommon(v)),
        ),
        if (p != null) ...[
          const AppGap.m(),
          AppText.section(l.privacyShowOnline),
          const AppGap.xs(),
          AppSelect<ShowOnlineTo>(
            value: p.showOnline,
            options: [
              (ShowOnlineTo.all, l.privacyShowAll),
              (ShowOnlineTo.contacts, l.privacyShowContacts),
              (ShowOnlineTo.nobody, l.privacyShowNobody),
            ],
            onChanged: (v) => guard(() => savePrivacy(ref, showOnline: v)),
          ),
          const AppGap.xs(),
          AppText.caption(l.privacyShowOnlineDescription),
        ],
      ],
    );
  }
}
