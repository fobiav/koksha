import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/accounts.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../calls/ui/leave_guard.dart';
import '../../security/ui/change_password.dart';
import '../../security/ui/delete_account.dart';
import '../../security/ui/devices_section.dart';
import 'settings_screen.dart' show confirmLogout;

/// The "Accounts" settings section: list, switching, logging out, adding;
/// devices, password and deleting of the current one.
class AccountsPanel extends ConsumerWidget {
  const AccountsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final state = ref.watch(accountsProvider).value ?? const AccountsState();
    final current = state.currentSession?.address;
    final ctl = ref.read(accountsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          children: [
            for (final s in state.accounts)
              AppSettingRow(
                title: s.displayName,
                description: s.address == current ? l.accountsCurrent(s.address) : s.address,
                control: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (s.address != current)
                      AppButton(
                        label: l.accountsSwitch,
                        onPressed: () async {
                          if (await confirmLeaveCall(context, ref)) await ctl.switchTo(s.address);
                        },
                      ),
                    const AppGap.s(),
                    AppIconButton(
                      icon: AppIcons.logout,
                      tooltip: l.accountsLogout,
                      onPressed: () => confirmLogout(context, ref, s.address),
                    ),
                  ],
                ),
              ),
            const AppGap.s(),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: l.accountsAdd,
                icon: AppIcons.add,
                onPressed: () async {
                  final adding = ref.read(addingAccountProvider.notifier);
                  if (await confirmLeaveCall(context, ref)) adding.set(true);
                },
              ),
            ),
          ],
        ),
        if (ref.watch(currentSessionProvider) case final me?) ...[
          const AppGap.l(),
          DevicesSection(address: me.address),
          const AppGap.l(),
          AppText.heading(l.signInTitle),
          AppSettingRow(
            title: l.authPassword,
            description: l.passwordRowHint,
            control: AppButton(
              label: l.passwordChange,
              variant: AppButtonVariant.secondary,
              onPressed: () => showChangePasswordDialog(context),
            ),
          ),
          AppSettingRow(
            title: l.accountDelete,
            // There may be several of them in the list above.
            description: '${me.address}\n${l.accountDeleteHint}',
            control: AppButton(
              label: l.accountDelete,
              variant: AppButtonVariant.danger,
              onPressed: () => showDeleteAccountDialog(context, ref),
            ),
          ),
        ],
      ],
    );
  }
}
