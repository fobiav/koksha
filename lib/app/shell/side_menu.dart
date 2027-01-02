import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/accounts/accounts.dart';
import '../../core/accounts/profile.dart';
import '../../core/desktop/compact.dart';
import '../../core/extensions/extensions.dart';
import '../../core/messaging/messaging.dart';
import '../../core/messaging/presence.dart';
import '../../core/platform.dart';
import '../../core/settings/settings_registry.dart';
import '../../core/settings/settings_store.dart';
import '../../features/calls/ui/leave_guard.dart';
import '../../features/chats/ui/dialogs.dart';
import '../../features/chats/ui/room_list.dart';
import '../../features/contacts/state/contacts_state.dart';
import '../../features/contacts/ui/address_text.dart';
import '../../features/contacts/ui/invite_friend.dart';
import '../../features/contacts/ui/person_avatar.dart';
import '../../features/contacts/ui/status_menu.dart';
import '../../features/extensions/ui/extension_switches.dart';
import '../../features/reports/state/reports_state.dart';
import '../../features/reports/ui/report_dialog.dart';
import '../../features/settings/ui/profile_panel.dart';
import '../../features/spaces/ui/space_dialogs.dart';
import '../../l10n/l10n.dart';
import '../../ui/kit/kit.dart';
import '../../ui/theme/themes.dart';
import '../../ui/theme/tokens.dart';
import '../navigation.dart';

/// The ☰ menu: me and my status, accounts, everything else.
Future<void> showSideMenu(BuildContext context, WidgetRef ref) async {
  // The action runs after closing, on the screen under the menu.
  final action = await showAppSideMenu<void Function()>(
    context,
    builder: (_) => _SideMenu(host: context, hostRef: ref),
  );
  if (context.mounted) action?.call();
}

class _SideMenu extends ConsumerWidget {
  const _SideMenu({required this.host, required this.hostRef});

  final BuildContext host;
  final WidgetRef hostRef;

  void _night(WidgetRef ref, bool on) {
    final store = ref.read(settingsProvider.notifier);
    if (on) {
      store.set(themeSetting, store.valueOf(lastDarkThemeSetting));
    } else {
      store
        ..set(lastDarkThemeSetting, store.valueOf(themeSetting))
        ..set(themeSetting, AppThemeId.light);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final accounts = ref.watch(accountsProvider).value ?? const AccountsState();
    final me = ref.watch(currentSessionProvider);
    final ctl = ref.read(accountsProvider.notifier);
    final privacy = ref.watch(privacyProvider);
    final status = privacy?.status ?? UserStatus.online;
    final requests = ref.watch(incomingCountProvider);
    final reports = ref.watch(freshReportsProvider);
    final switches = ref.watch(extensionsProvider).switches;
    final compact = ref.watch(compactProvider).on;
    final night = watchSetting(ref, themeSetting) != AppThemeId.light;

    Widget item(IconData icon, String label, void Function() run, {Widget? trailing}) =>
        AppSideMenuItem(icon: icon, label: label, trailing: trailing, onTap: () => Navigator.of(context).pop(run));
    void Function() open(AppSection s) =>
        () => hostRef.read(navigationProvider.notifier).open(s);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppPressable(
                    label: l.profilePhoto,
                    circle: true,
                    onPressed: me == null ? null : () => Navigator.of(context).pop(() => showMyPhotoDialog(host, me)),
                    child: PersonAvatar(
                      address: me?.address ?? '',
                      name: me?.displayName ?? '',
                      size: 48,
                      presence: statusDot(status),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (me != null)
                    AddressText(
                      me.address,
                      name: AppText.heading(me.displayName, maxLines: 1),
                      style: AppTextStyle.caption,
                    ),
                  if (privacy != null) ...[
                    const SizedBox(height: 8),
                    Builder(
                      builder: (bctx) => AppStatusButton(
                        dot: statusDot(status),
                        label: statusLabel(status, l, feminine: ref.watch(feminineProvider)),
                        onTap: () {
                          final box = bctx.findRenderObject()! as RenderBox;
                          final at = box.localToGlobal(box.size.bottomLeft(Offset.zero));
                          // Inside the side menu, as far from its right edge as from the left one.
                          pickStatus(context, ref, at, maxWidth: appSideMenuWidth - 2 * at.dx);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: AppIconButton(
                icon: AppIcons.close,
                tooltip: l.sideMenuClose,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
        const AppDivider(),
        for (final a in accounts.accounts)
          if (a.address != me?.address)
            AppSideMenuItem(
              leading: PersonAvatar(address: a.address, name: a.displayName, size: 32, dot: false),
              label: a.displayName,
              onTap: () => Navigator.of(context).pop(() async {
                if (await confirmLeaveCall(host, hostRef)) await ctl.switchTo(a.address);
              }),
            ),
        item(AppIcons.add, l.accountsAdd, () async {
          final adding = hostRef.read(addingAccountProvider.notifier);
          if (await confirmLeaveCall(host, hostRef)) adding.set(true);
        }),
        const AppDivider(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              // On a computer they are in the title bar, if it has room.
              if ((isAndroid || compact) && switches.isNotEmpty) ...[
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: t.space.l, vertical: t.space.xs),
                  child: AppText.section(l.extTitle),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(t.space.l, t.space.xs, t.space.l, t.space.m),
                  child: Wrap(
                    spacing: t.space.s,
                    runSpacing: t.space.s,
                    children: [
                      for (final s in extensionSwitches(hostRef, l, switches))
                        AppSwitchChip(s, size: AppSwitchChip.large),
                    ],
                  ),
                ),
              ],
              item(AppIcons.bookmark, l.sideSaved, () => openSaved(host, hostRef)),
              item(
                AppIcons.contacts,
                l.navContacts,
                open(AppSection.contacts),
                trailing: requests > 0 ? AppBadge(count: requests) : null,
              ),
              item(AppIcons.personAdd, l.sideInviteFriend, () => showInviteFriendDialog(host, hostRef)),
              item(AppIcons.group, l.sideCreateGroup, () => showNewGroupDialog(host, hostRef)),
              item(AppIcons.spaces, l.sideCreateSpace, () => showNewSpaceDialog(host, hostRef)),
              item(AppIcons.link, l.sideJoinSpace, () => showJoinSpaceDialog(host, hostRef)),
              for (final e in ref.watch(extensionsProvider).running)
                for (final b in e.menuButtons)
                  item(AppIcons.extension, '${b.icon} ${b.title}'.trim(), () {
                    hostRef.read(extensionsProvider.notifier).button(e.id, b.id);
                  }),
              // The program's own machine, not a place to talk: apart from the
              // servers with channels above.
              const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: AppDivider()),
              item(AppIcons.settings, l.navSettings, open(AppSection.settings)),
              item(AppIcons.host, l.navServers, open(AppSection.servers)),
              if (ref.watch(hasReportsProvider))
                item(
                  AppIcons.bug,
                  l.reportsTitle,
                  open(AppSection.reports),
                  trailing: reports > 0 ? AppBadge(count: reports) : null,
                ),
              AppSideMenuItem(
                icon: AppIcons.night,
                label: l.sideNight,
                trailing: AppSwitch(value: night, onChanged: (v) => _night(ref, v)),
                onTap: () => _night(ref, !night),
              ),
              if (ref.watch(windowShaperProvider) != null)
                item(
                  compact ? AppIcons.compactExit : AppIcons.compact,
                  compact ? l.compactExit : l.compactMode,
                  () => hostRef.read(compactProvider.notifier).set(!compact),
                ),
              if (me != null) item(AppIcons.logout, l.accountsLogout, () => _confirmLogout(host, hostRef, me.address)),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(t.space.l, t.space.s, t.space.s, t.space.s),
          child: Row(
            children: [
              GestureDetector(
                // The component showcase is for development and has no menu item.
                onLongPress: () => Navigator.of(context).pop(open(AppSection.showcase)),
                child: AppText.caption(l.appName),
              ),
              SizedBox(width: t.space.s),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: AppButton(
                    label: l.reportMenu,
                    icon: AppIcons.bug,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => Navigator.of(context).pop(() => showReportDialog(host)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _confirmLogout(BuildContext context, WidgetRef ref, String address) async {
  final l = L10n.of(context);
  final ctl = ref.read(accountsProvider.notifier);
  final ok = await showAppDialog<bool>(
    context,
    title: l.accountsLogout,
    content: (_) => AppText(l.logoutAsk(address)),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop(false)),
      AppButton(
        label: l.accountsLogout,
        variant: AppButtonVariant.danger,
        onPressed: () => Navigator.of(ctx).pop(true),
      ),
    ],
  );
  if (ok == true) await ctl.logout(address);
}
