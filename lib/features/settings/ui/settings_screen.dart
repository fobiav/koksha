import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/accounts/profile.dart';
import '../../../core/calls/calls.dart' show mediaDevicesProvider;
import '../../../core/settings/setting.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../admin/ui/admin_panel.dart';
import '../../extensions/ui/extensions_panel.dart';
import '../../security/state/security_state.dart';
import '../../security/ui/security_panel.dart';
import '../../update/ui/update_views.dart';
import 'accounts_panel.dart';
import 'appearance_panel.dart';
import 'connection_panel.dart';
import 'hotkey_row.dart';
import 'mic_test_panel.dart';
import 'muted_panel.dart';
import 'privacy_panel.dart';
import 'profile_panel.dart';
import 'settings_list.dart';
import 'stickers_panel.dart';
import 'storage_panel.dart';

/// The settings window: sections on the left, a page on the right. Pages with
/// ordinary settings are built from the registry (nothing specific here except
/// the theme, which has cards with its colours).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.initial});

  /// The section opened at once.
  final SettingsSection? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final me = ref.watch(currentSessionProvider);
    // Asked for while the window opens and kept until it closes: pages do not fill in before the
    // eyes when sections are switched.
    for (final p in <ProviderListenable<Object?>>[
      discoverableProvider,
      birthdayProvider,
      accountStatusProvider,
      mediaDevicesProvider,
      cacheSizeProvider,
      serverFilesProvider,
    ]) {
      ref.listen(p, (_, _) {});
    }
    final admin = ref.watch(myProfileProvider).value?.admin ?? false;

    AppNavPage section(SettingsSection s, IconData icon, {Widget? above, Widget? below}) => AppNavPage(
      id: s.name,
      icon: icon,
      label: s.label(l),
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?above,
          SettingsList(s),
          if (below != null) ...[const AppGap.m(), below],
        ],
      ),
    );

    return AppNavPanel(
      title: l.settingsTitle,
      initial: initial?.name,
      pages: [
        AppNavPage(id: 'profile', icon: AppIcons.contacts, label: l.profileTitle, builder: (_) => const ProfilePanel()),
        section(SettingsSection.calls, AppIcons.mic, above: const MicTestPanel()),
        if (visibleSettings(SettingsSection.hotkeys).isNotEmpty)
          section(SettingsSection.hotkeys, AppIcons.keyboard, above: const HotkeysNote()),
        section(SettingsSection.notifications, AppIcons.unmuted, below: const MutedPanel()),
        section(SettingsSection.sounds, AppIcons.volume),
        AppNavPage(
          id: 'appearance',
          icon: AppIcons.palette,
          label: l.settingsSectionAppearance,
          builder: (_) => const AppearancePanel(),
        ),
        AppNavPage(
          id: 'extensions',
          icon: AppIcons.extension,
          label: l.extTitle,
          builder: (_) => const ExtensionsPanel(),
        ),
        AppNavPage(
          id: 'stickers',
          icon: AppIcons.sticker,
          label: l.panelStickers,
          builder: (_) => const StickersPanel(),
        ),
        AppNavPage(id: 'privacy', icon: AppIcons.lock, label: l.privacyTitle, builder: (_) => const PrivacyPanel()),
        AppNavPage(id: 'security', icon: AppIcons.key, label: l.securityTitle, builder: (_) => const SecurityPanel()),
        AppNavPage(
          id: 'accounts',
          icon: AppIcons.person,
          label: l.accountsTitle,
          builder: (_) => const AccountsPanel(),
        ),
        if (visibleSettings(SettingsSection.desktop).isNotEmpty)
          section(SettingsSection.desktop, AppIcons.window, below: const UpdatePanel()),
        section(SettingsSection.storage, AppIcons.backup, below: const StoragePanel()),
        AppNavPage(
          id: SettingsSection.connection.name,
          icon: AppIcons.connection,
          label: SettingsSection.connection.label(l),
          builder: (_) => const ConnectionPanel(),
        ),
        if (admin)
          AppNavPage(id: 'admin', icon: AppIcons.server, label: l.adminTitle, builder: (_) => const AdminPanel()),
      ],
      action: me == null
          ? null
          : (icon: AppIcons.logout, label: l.settingsLogout, onTap: () => confirmLogout(context, ref, me.address)),
    );
  }
}

/// Ask and log out of the account.
Future<void> confirmLogout(BuildContext context, WidgetRef ref, String address) async {
  final l = L10n.of(context);
  final ok = await showAppDialog<bool>(
    context,
    title: l.accountsLogout,
    content: (_) => AppText(l.accountsLogoutConfirm(address)),
    actions: (ctx) => [
      AppButton(label: l.authCancel, onPressed: () => Navigator.of(ctx).pop(false)),
      AppButton(
        label: l.settingsLogout,
        variant: AppButtonVariant.danger,
        onPressed: () => Navigator.of(ctx).pop(true),
      ),
    ],
  );
  if (ok == true) await ref.read(accountsProvider.notifier).logout(address);
}
