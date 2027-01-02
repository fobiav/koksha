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
import 'notifications_extra.dart';
import 'privacy_panel.dart';
import 'profile_panel.dart';
import 'settings_list.dart';
import 'stickers_panel.dart';
import 'storage_panel.dart';
import 'voice_messages_panel.dart';
import 'voice_page.dart';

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
      myProfileProvider,
      discoverableProvider,
      birthdayProvider,
      accountStatusProvider,
      devicesProvider,
      mediaDevicesProvider,
      cacheSizeProvider,
      serverFilesProvider,
    ]) {
      ref.listen(p, (_, _) {});
    }
    final admin = ref.watch(myProfileProvider).value?.admin ?? false;

    AppNavPage section(SettingsSection s, IconData icon, {Widget? below}) => AppNavPage(
      id: s.name,
      icon: icon,
      label: s.label(l),
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsList(s),
          if (below != null) ...[const AppGap.m(), below],
        ],
      ),
    );

    /// The section and what is below its settings.
    Widget part(SettingsSection s) => switch (s) {
      SettingsSection.appearance => const AppearancePanel(),
      SettingsSection.desktop => const _Below(
        SettingsSection.desktop,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [VoiceMessagesPanel(), AppGap.l(), UpdatePanel()],
        ),
      ),
      SettingsSection.storage => const _Below(SettingsSection.storage, StoragePanel()),
      SettingsSection.connection => const ConnectionPanel(),
      _ => SettingsList(s),
    };
    // Sections that share a page, each in its own tab.
    AppNavPage tabs(String id, IconData icon, String label, List<(SettingsSection, String)> sections) => AppNavPage(
      id: id,
      icon: icon,
      label: label,
      builder: (_) => _Tabs(sections: sections, initial: initial, part: part),
    );
    AppNavPage headed(String id, IconData icon, String label, List<(String, Widget)> parts, {String? title}) =>
        AppNavPage(
          id: id,
          icon: icon,
          label: label,
          title: title,
          builder: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (title, part)) in parts.indexed) ...[
                if (i > 0) const AppGap.l(),
                AppText.heading(title),
                const AppGap.m(),
                part,
              ],
            ],
          ),
        );

    return AppNavPanel(
      title: l.settingsTitle,
      initial: switch (initial) {
        null => null,
        SettingsSection.appearance || SettingsSection.sounds => 'personal',
        SettingsSection.desktop ||
        SettingsSection.voiceMessages ||
        SettingsSection.storage ||
        SettingsSection.connection => 'app',
        SettingsSection.camera || SettingsSection.stream => 'video',
        final s => s.name,
      },
      pages: [
        AppNavPage(id: 'profile', icon: AppIcons.contacts, label: l.profileTitle, builder: (_) => const ProfilePanel()),
        AppNavPage(
          id: 'accounts',
          icon: AppIcons.person,
          label: l.accountsTitle,
          builder: (_) => const AccountsPanel(),
        ),
        AppNavPage(
          id: SettingsSection.calls.name,
          icon: AppIcons.mic,
          label: SettingsSection.calls.label(l),
          builder: (_) => const VoicePage(),
        ),
        headed('video', AppIcons.screenShare, l.settingsVideo, [
          for (final s in [SettingsSection.camera, SettingsSection.stream]) (s.label(l), SettingsList(s)),
        ]),
        if (visibleSettings(SettingsSection.hotkeys).isNotEmpty)
          AppNavPage(
            id: SettingsSection.hotkeys.name,
            icon: AppIcons.keyboard,
            label: SettingsSection.hotkeys.label(l),
            builder: (_) => const HotkeysPanel(),
          ),
        section(SettingsSection.notifications, AppIcons.unmuted, below: const NotificationsExtra()),
        tabs('personal', AppIcons.palette, l.settingsPersonal, [
          for (final s in [SettingsSection.appearance, SettingsSection.sounds]) (s, s.label(l)),
        ]),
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
        headed('protection', AppIcons.lock, l.securityTitle, title: l.settingsProtection, [
          (l.privacyTitle, const PrivacyPanel()),
          (l.securityTitle, const SecurityPanel()),
        ]),
        tabs('app', AppIcons.window, SettingsSection.desktop.label(l), [
          if (visibleSettings(SettingsSection.desktop).isNotEmpty) (SettingsSection.desktop, l.settingsGeneral),
          for (final s in [SettingsSection.storage, SettingsSection.connection]) (s, s.label(l)),
        ]),
        if (admin)
          AppNavPage(id: 'admin', icon: AppIcons.server, label: l.adminTitle, builder: (_) => const AdminPanel()),
      ],
      action: me == null
          ? null
          : (icon: AppIcons.logout, label: l.settingsLogout, onTap: () => confirmLogout(context, ref, me.address)),
    );
  }
}

/// Settings of a section and a panel below them.
class _Below extends StatelessWidget {
  const _Below(this.section, this.panel);

  final SettingsSection section;
  final Widget panel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [SettingsList(section), const AppGap.m(), panel],
  );
}

/// Several sections on one page, one is shown at a time.
class _Tabs extends StatefulWidget {
  const _Tabs({required this.sections, required this.initial, required this.part});

  final List<(SettingsSection, String)> sections;
  final SettingsSection? initial;
  final Widget Function(SettingsSection section) part;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  late SettingsSection _now = widget.sections
      .map((s) => s.$1)
      .firstWhere((s) => s == widget.initial, orElse: () => widget.sections.first.$1);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppSegmented<SettingsSection>(
        expand: true,
        segments: [for (final (s, label) in widget.sections) AppSegment(s, label)],
        value: _now,
        onChanged: (s) => setState(() => _now = s),
      ),
      const AppGap.l(),
      KeyedSubtree(key: ValueKey(_now), child: widget.part(_now)),
    ],
  );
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
