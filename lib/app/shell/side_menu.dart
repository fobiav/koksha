import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/accounts/accounts.dart';
import '../../core/accounts/profile.dart';
import '../../core/errors.dart';
import '../../core/messaging/messaging.dart';
import '../../core/messaging/presence.dart';
import '../../core/settings/settings_registry.dart';
import '../../core/settings/settings_store.dart';
import '../../features/calls/ui/leave_guard.dart';
import '../../features/chats/ui/dialogs.dart';
import '../../features/chats/ui/room_list.dart';
import '../../features/contacts/state/contacts_state.dart';
import '../../features/contacts/ui/person_avatar.dart';
import '../../features/contacts/ui/status_menu.dart';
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
    final me = accounts.currentSession;
    final ctl = ref.read(accountsProvider.notifier);
    final privacy = ref.watch(privacyProvider);
    final status = privacy?.status ?? UserStatus.online;
    final requests = ref.watch(incomingCountProvider);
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
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PersonAvatar(
                    address: me?.address ?? '',
                    name: me?.displayName ?? '',
                    size: 48,
                    presence: statusDot(status),
                  ),
                  const SizedBox(height: 10),
                  AppText.heading(me?.displayName ?? '', maxLines: 1),
                  AppText.caption(me?.address ?? '', maxLines: 1),
                  if (privacy != null) ...[
                    const SizedBox(height: 10),
                    Builder(
                      builder: (bctx) => AppStatusButton(
                        dot: statusDot(status),
                        label: statusLabel(status, l, feminine: ref.watch(feminineProvider)),
                        onTap: () {
                          final box = bctx.findRenderObject()! as RenderBox;
                          pickStatus(context, ref, box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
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
            padding: const EdgeInsets.symmetric(vertical: 6),
            children: [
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
              item(AppIcons.host, l.navServers, open(AppSection.servers)),
              item(AppIcons.settings, l.navSettings, open(AppSection.settings)),
              AppSideMenuItem(
                icon: AppIcons.night,
                label: l.sideNight,
                trailing: AppSwitch(value: night, onChanged: (v) => _night(ref, v)),
                onTap: () => _night(ref, !night),
              ),
              if (me != null) item(AppIcons.logout, l.accountsLogout, () => _confirmLogout(host, hostRef, me.address)),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(18, t.space.m, 18, t.space.m),
          child: GestureDetector(
            // The component showcase is for development and has no menu item.
            onLongPress: () => Navigator.of(context).pop(open(AppSection.showcase)),
            child: AppText.caption(l.appName),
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

/// Personal invite: a friend signs up with the link and lands in my contacts.
Future<void> showInviteFriendDialog(BuildContext context, WidgetRef ref) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  PersonalInviteLink invite;
  try {
    invite = await c.personalInvite(renew: false);
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  await showAppDialog<void>(
    context,
    title: l.sideInviteFriend,
    content: (_) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.muted(l.inviteFriendText),
          const AppGap.m(),
          AppCard(child: SelectableText(invite.link)),
          const AppGap.s(),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: l.spaceInviteRenew,
              icon: AppIcons.retry,
              variant: AppButtonVariant.ghost,
              onPressed: () async {
                try {
                  final next = await c.personalInvite(renew: true);
                  if (!ctx.mounted) return;
                  setState(() => invite = next);
                  showAppToast(ctx, l.spaceInviteRenewed);
                } catch (e) {
                  if (ctx.mounted) showError(ctx, e);
                }
              },
            ),
          ),
        ],
      ),
    ),
    actions: (ctx) => [
      AppButton(label: l.close, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.inviteFriendCopy,
        icon: AppIcons.copy,
        variant: AppButtonVariant.primary,
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: l.inviteFriendMessage(invite.link)));
          if (ctx.mounted) Navigator.of(ctx).pop();
          if (context.mounted) showAppToast(context, l.inviteFriendCopied, tone: AppStatusTone.success);
        },
      ),
    ],
  );
}
