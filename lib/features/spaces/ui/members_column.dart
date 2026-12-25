import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/messaging/avatars.dart';
import '../../../core/messaging/members.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../contacts/ui/person_card.dart';
import '../../contacts/ui/person_menu.dart';
import '../state/members_panel.dart';
import '../state/spaces_state.dart';
import 'proposals.dart';
import 'space_dialogs.dart';

/// Members of the server whose channel is open: a strip of avatars or with
/// names. Those online come first.
class MembersColumn extends ConsumerWidget {
  const MembersColumn({super.key, required this.spaceId, required this.wide});

  final String spaceId;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final me = ref.watch(clientProvider)?.me();
    final members = [...ref.watch(membersProvider(spaceId)).value ?? const <MemberItem>[]]
      ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
    bool isOnline(MemberItem m) {
      final p = ref.watch(presenceProvider(m.address));
      return m.address == me || (p != null && p.activity != PresenceActivity.offline);
    }

    final online = members.where(isOnline).toList();
    final offline = [
      for (final m in members)
        if (!online.contains(m)) m,
    ];
    final space = ref.watch(spacesProvider).where((s) => s.space.roomId == spaceId).firstOrNull;
    final canInvite = space?.space.canInvite ?? false;
    final invite = space == null
        ? null
        : canInvite
        ? () => showSpaceInviteDialog(context, ref, space)
        : () => showProposeDialog(context, ref, space);
    final inviteLabel = canInvite ? l.spaceInvite : l.proposeTitle;
    void menu(MemberItem m, Offset at) =>
        showPersonMenu(context, ref, address: m.address, name: m.displayName, at: at, room: space?.space);
    final panel = ref.read(membersPanelProvider.notifier);
    final myDot = statusDot(ref.watch(privacyProvider)?.status ?? UserStatus.online);

    // The own dot comes from the status: the server says nothing about oneself.
    Widget avatar(MemberItem m, double size) => m.address == me
        ? PersonAvatar(address: m.address, name: m.displayName, size: size, presence: myDot)
        : PersonAvatar(address: m.address, name: m.displayName, size: size);

    if (!wide) {
      Widget small(MemberItem m) => AppHover(
        circle: true,
        tooltip: m.displayName,
        onTap: m.address == me ? null : () => showPersonCard(context, ref, m.address),
        onMenu: m.address == me ? null : (at) => menu(m, at),
        child: avatar(m, 40),
      );
      return AppMembersRail(
        online: [for (final m in online) small(m)],
        offline: [for (final m in offline) small(m)],
        countTooltip: l.membersExpand,
        onExpand: () => panel.expand(true),
        addTooltip: inviteLabel,
        onAdd: invite,
      );
    }
    Widget row(MemberItem m, {bool faded = false}) => AppMemberRow(
      avatar: avatar(m, 32),
      name: m.displayName,
      color: ref.watch(personColorProvider(m.address)),
      owner: m.role == Role.owner,
      faded: faded,
      onTap: m.address == me ? null : () => showPersonCard(context, ref, m.address),
      onMenu: m.address == me ? null : (at) => menu(m, at),
    );
    return Container(
      width: ref.watch(membersWidthProvider),
      color: t.colors.members,
      child: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          Row(
            children: [
              Expanded(
                child: invite == null
                    ? AppListSection(l.membersTitle)
                    : AppButton(label: inviteLabel, icon: AppIcons.add, onPressed: invite),
              ),
              const AppGap.xs(),
              AppIconButton(icon: AppIcons.next, tooltip: l.membersCollapse, onPressed: () => panel.expand(false)),
            ],
          ),
          const AppGap.s(),
          AppListSection(l.membersOnline(online.length)),
          for (final m in online) row(m),
          if (offline.isNotEmpty) ...[
            const AppGap.s(),
            AppListSection(l.membersOffline(offline.length)),
            for (final m in offline) row(m, faded: true),
          ],
        ],
      ),
    );
  }
}
