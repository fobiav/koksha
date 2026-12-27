// Windows and menus of the "Servers" section: new server, joining by invite,
// inviting, new channel, renaming, leaving, server and channel menus.

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../auth/data/auth_repository.dart';
import '../../chats/ui/add_people.dart';
import '../../chats/ui/delete_room.dart';
import '../../chats/ui/dialogs.dart';
import '../../chats/ui/room_list.dart';
import '../../chats/ui/shared_media.dart';
import '../../contacts/ui/avatar_picker.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../windows/ui/chat_window.dart';
import '../state/spaces_state.dart';
import 'proposals.dart';

/// The first text channel of a server: it opens when the server is chosen.
RoomItem? firstTextChannel(SpaceItem s) =>
    s.channels.where((c) => c.channel?.voice != true).firstOrNull ?? s.channels.firstOrNull;

/// Open a server and its first text channel.
void openSpace(WidgetRef ref, String spaceId) {
  ref.read(selectedSpaceProvider.notifier).select(spaceId);
  final s = ref.read(spacesProvider).where((s) => s.space.roomId == spaceId).firstOrNull;
  final first = s == null ? null : firstTextChannel(s);
  if (first != null) ref.read(selectedRoomProvider.notifier).select(first.roomId);
}

/// New server: a name. Joining by invite starts from the same window.
Future<void> showNewSpaceDialog(BuildContext context, WidgetRef ref) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  List<Person> contacts;
  try {
    contacts = (await c.contacts()).contacts;
  } catch (_) {
    // The server is created without contacts too, people can be invited later.
    contacts = const [];
  }
  if (!context.mounted) return;
  final chosen = <String>{};
  final name = TextEditingController();
  Uint8List? image;
  final result = await showAppDialog<String>(
    context,
    owned: [name],
    title: l.spaceNew,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AvatarField(image: image, square: true, onChanged: (v) => setState(() => image = v)),
          const AppGap.m(),
          AppTextField(controller: name, label: l.spaceName, autofocus: true),
          if (contacts.isNotEmpty) ...[
            const AppGap.m(),
            AppText.section(l.spaceInviteWho),
            const AppGap.xs(),
            ContactChecklist(contacts: contacts, chosen: chosen),
          ],
          const AppGap.s(),
          AppText.muted(l.spaceNewHint),
        ],
      ),
    ),
    actions: (ctx) => [
      AppButton(
        label: l.spaceJoin,
        variant: AppButtonVariant.ghost,
        icon: AppIcons.link,
        onPressed: () => Navigator.of(ctx).pop('join'),
      ),
      AppButton(
        label: l.spaceCreate,
        variant: AppButtonVariant.primary,
        onPressed: () async {
          if (name.text.trim().isEmpty) return;
          try {
            final id = await c.createSpace(name: name.text);
            if (ctx.mounted) Navigator.of(ctx).pop(id);
            // The server already exists: a failure here is no reason to create
            // it again.
            if (image case final i?) await c.setRoomAvatar(roomId: id, image: i);
            for (final address in chosen) {
              await c.sendSpaceInvite(space: id, address: address, history: true);
            }
          } catch (e) {
            if (context.mounted) showError(context, e, api: {ErrorCode.forbidden: l.groupCantAdd});
          }
        },
      ),
    ],
  );
  if (!context.mounted || result == null) return;
  if (result == 'join') {
    await showJoinSpaceDialog(context, ref);
  } else {
    openSpace(ref, result);
  }
}

/// Joining by an invite link pasted by hand.
Future<void> showJoinSpaceDialog(BuildContext context, WidgetRef ref) async {
  final l = L10n.of(context);
  final link = TextEditingController();
  String? error;
  final code = await showAppDialog<SpaceCode>(
    context,
    owned: [link],
    title: l.spaceJoin,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AppTextField(
        controller: link,
        label: l.spaceJoinLink,
        hint: 'https://…/join#space=…',
        error: error,
        autofocus: true,
        onChanged: (_) => setState(() => error = null),
      ),
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.spaceJoinAction,
        variant: AppButtonVariant.primary,
        onPressed: () {
          final parsed = ref.read(authRepositoryProvider).parseInvite(link.text)?.space;
          if (parsed == null) {
            showAppToast(ctx, l.spaceJoinBadLink, tone: AppStatusTone.danger);
            return;
          }
          Navigator.of(ctx).pop(parsed);
        },
      ),
    ],
  );
  if (code != null && context.mounted) await joinSpace(context, ref, code);
}

/// An invite from the link that opened the app: ask and join.
Future<void> confirmJoinSpace(BuildContext context, WidgetRef ref, SpaceCode invite) async {
  final l = L10n.of(context);
  final server = invite.space.split('@').last;
  final ok = await showAppDialog<bool>(
    context,
    title: l.spaceJoin,
    content: (ctx) => AppText(l.spaceJoinAsk(server)),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop(false)),
      AppButton(
        label: l.spaceJoinAction,
        variant: AppButtonVariant.primary,
        onPressed: () => Navigator.of(ctx).pop(true),
      ),
    ],
  );
  if (ok == true && context.mounted) await joinSpace(context, ref, invite);
}

/// Join a server by an invite and open it.
Future<void> joinSpace(BuildContext context, WidgetRef ref, SpaceCode invite) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  try {
    final id = await c.joinSpace(space: invite.space, code: invite.code, history: invite.history);
    openSpace(ref, id);
  } catch (e) {
    if (context.mounted) {
      showError(context, e, api: {ErrorCode.forbidden: l.spaceJoinBadCode, ErrorCode.notFound: l.spaceJoinBadCode});
    }
  }
}

/// Invite to a server: contacts get a message, others a link (copy it, replace
/// it with a new one).
Future<void> showSpaceInviteDialog(BuildContext context, WidgetRef ref, SpaceItem s) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  SpaceInviteLink invite;
  var history = HistoryChoice.byDefault(s.space);
  try {
    invite = await c.spaceInvite(space: s.space.roomId, renew: false, history: history);
  } catch (e) {
    if (context.mounted) showError(context, e, api: {ErrorCode.forbidden: l.spaceAdminOnly});
    return;
  }
  if (!context.mounted) return;
  await showAppDialog<void>(
    context,
    title: '${l.spaceInvite}: ${s.space.title}',
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HistoryChoice(
            room: s.space,
            onChanged: (v) async {
              history = v;
              try {
                final next = await c.spaceInvite(space: s.space.roomId, renew: false, history: v);
                // The box could have been pressed again meanwhile.
                if (ctx.mounted && history == v) setState(() => invite = next);
              } catch (e) {
                if (ctx.mounted) showError(ctx, e);
              }
            },
            builder: (history) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText.section(l.peopleFromContacts),
                const AppGap.xs(),
                AddFromContacts(room: s.space, history: history),
              ],
            ),
          ),
          const AppGap.m(),
          AppText.section(l.peopleByLink),
          const AppGap.xs(),
          AppText.muted(l.spaceInviteText),
          const AppGap.m(),
          AppCard(child: SelectableText(invite.link)),
          const AppGap.m(),
          AppButtons(
            children: [
              AppButton(
                label: l.spaceInviteCopy,
                icon: AppIcons.copy,
                variant: AppButtonVariant.primary,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: invite.link));
                  if (ctx.mounted) showAppToast(ctx, l.spaceInviteCopied, tone: AppStatusTone.success);
                },
              ),
              AppButton(
                label: l.spaceInviteRenew,
                icon: AppIcons.retry,
                variant: AppButtonVariant.ghost,
                onPressed: () async {
                  try {
                    final next = await c.spaceInvite(space: s.space.roomId, renew: true, history: history);
                    setState(() => invite = next);
                    if (ctx.mounted) showAppToast(ctx, l.spaceInviteRenewed);
                  } catch (e) {
                    if (ctx.mounted) showError(ctx, e);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    ),
    actions: (ctx) => [AppButton(label: l.close, onPressed: () => Navigator.of(ctx).pop())],
  );
}

/// New channel: name, whether voice, whether private (and who is in it).
Future<void> showNewChannelDialog(BuildContext context, WidgetRef ref, SpaceItem s, {bool voice = false}) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  List<MemberItem> members;
  try {
    members = (await c.members(roomId: s.space.roomId)).where((m) => m.active && m.address != c.me()).toList();
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  final name = TextEditingController();
  var private = false;
  final chosen = <String>{};
  final id = await showAppDialog<String>(
    context,
    owned: [name],
    title: l.channelNew,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(controller: name, label: l.channelName, autofocus: true),
          const AppGap.s(),
          AppCheckbox(value: voice, label: l.channelVoice, onChanged: (v) => setState(() => voice = v)),
          AppCheckbox(value: private, label: l.channelPrivate, onChanged: (v) => setState(() => private = v)),
          if (private)
            for (final m in members.where((m) => m.role == Role.member))
              AppCheckbox(
                value: chosen.contains(m.address),
                label: m.displayName,
                leading: PersonAvatar(address: m.address, name: m.displayName, size: 28, dot: false),
                onChanged: (v) => setState(() => v ? chosen.add(m.address) : chosen.remove(m.address)),
              ),
        ],
      ),
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.spaceCreate,
        variant: AppButtonVariant.primary,
        onPressed: () async {
          if (name.text.trim().isEmpty) return;
          try {
            final id = await c.createChannel(
              space: s.space.roomId,
              name: name.text,
              voice: voice,
              private: private,
              members: private ? chosen.toList() : const [],
            );
            if (ctx.mounted) Navigator.of(ctx).pop(id);
          } catch (e) {
            if (ctx.mounted) showError(ctx, e, api: {ErrorCode.forbidden: l.spaceAdminOnly});
          }
        },
      ),
    ],
  );
  if (id != null) ref.read(selectedRoomProvider.notifier).select(id);
}

/// Who sees the channel: everyone or only the chosen (and admins).
Future<void> showChannelAccessDialog(BuildContext context, WidgetRef ref, SpaceItem s, RoomItem ch) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  List<MemberItem> members;
  final chosen = <String>{};
  try {
    members = [
      for (final m in await c.members(roomId: s.space.roomId))
        if (m.active && m.role == Role.member) m,
    ];
    chosen.addAll([
      for (final m in await c.members(roomId: ch.roomId))
        if (m.active && m.role == Role.member) m.address,
    ]);
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  var private = ch.channel?.private ?? false;
  await showAppDialog<void>(
    context,
    title: l.channelAccessOf(ch.title),
    content: (_) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCheckbox(
            value: private,
            label: l.channelPrivate,
            description: l.channelAccessHint,
            onChanged: (v) => setState(() => private = v),
          ),
          if (private) ...[
            const AppGap.s(),
            if (members.isEmpty) AppText.muted(l.channelAccessNobody),
            for (final m in members)
              AppCheckbox(
                value: chosen.contains(m.address),
                label: m.displayName,
                leading: PersonAvatar(address: m.address, name: m.displayName, size: 28, dot: false),
                onChanged: (v) => setState(() => v ? chosen.add(m.address) : chosen.remove(m.address)),
              ),
          ],
        ],
      ),
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.channelSave,
        variant: AppButtonVariant.primary,
        onPressed: () async {
          try {
            await c.setChannelAccess(
              channel: ch.roomId,
              private: private,
              members: private ? chosen.toList() : const [],
            );
            if (ctx.mounted) Navigator.of(ctx).pop();
          } catch (e) {
            if (ctx.mounted) showError(ctx, e, api: {ErrorCode.forbidden: l.spaceAdminOnly});
          }
        },
      ),
    ],
  );
}

enum _SpaceAction { invite, propose, proposals, newChannel, rename, members, mute, leave, delete }

/// Server menu (in the header of the channel list and by the right button on
/// the icon).
Future<void> showSpaceMenu(BuildContext context, WidgetRef ref, SpaceItem s, Offset at) async {
  final l = L10n.of(context);
  final admin = canManage(s);
  final action = await showAppMenu<_SpaceAction>(context, at, [
    if (admin && s.space.proposals > 0)
      AppMenuItem(_SpaceAction.proposals, l.proposalsCount(s.space.proposals), icon: AppIcons.contacts),
    s.space.canInvite
        ? AppMenuItem(_SpaceAction.invite, l.spaceInvite, icon: AppIcons.personAdd)
        : AppMenuItem(_SpaceAction.propose, l.proposeTitle, icon: AppIcons.personAdd),
    if (s.space.canCreateChannels) AppMenuItem(_SpaceAction.newChannel, l.channelNew, icon: AppIcons.add),
    if (admin) AppMenuItem(_SpaceAction.rename, l.spaceRename, icon: AppIcons.edit),
    AppMenuItem(_SpaceAction.members, l.spaceMembers, icon: AppIcons.group),
    muteMenuItem(_SpaceAction.mute, s.space, l),
    const AppMenuItem.divider(),
    AppMenuItem(_SpaceAction.leave, l.spaceLeave, icon: AppIcons.exit, danger: true),
    if (canDeleteRoom(s.space)) AppMenuItem(_SpaceAction.delete, l.deleteSpace, icon: AppIcons.delete, danger: true),
  ]);
  if (action == null || !context.mounted) return;
  switch (action) {
    case _SpaceAction.invite:
      await showSpaceInviteDialog(context, ref, s);
    case _SpaceAction.propose:
      await showProposeDialog(context, ref, s);
    case _SpaceAction.proposals:
      await showProposalsDialog(context, ref, s);
    case _SpaceAction.delete:
      await showDeleteRoomDialog(context, ref, s.space);
    case _SpaceAction.newChannel:
      await showNewChannelDialog(context, ref, s);
    case _SpaceAction.rename:
      await showEditRoomDialog(context, ref, s.space, l.spaceRename);
    case _SpaceAction.mute:
      await switchMute(context, ref, s.space, at);
    case _SpaceAction.members:
      await showMembersDialog(context, ref, s.space);
    case _SpaceAction.leave:
      final open = ref.read(selectedSpaceProvider.notifier);
      if (await confirmLeaveGroup(context, ref, s.space)) open.select(null);
  }
}

enum _ChannelAction { media, window, up, down, rename, access, mute, delete }

/// New positions of channels after moving `index` by `delta` (−1 is up): only
/// those whose position changed.
Map<String, int> reorderedPositions(List<RoomItem> channels, int index, int delta) {
  final to = index + delta;
  if (to < 0 || to >= channels.length) return const {};
  final list = [...channels];
  final moved = list.removeAt(index);
  list.insert(to, moved);
  return {
    for (var i = 0; i < list.length; i++)
      if (list[i].channel?.position != i) list[i].roomId: i,
  };
}

/// Channel menu: up/down and rename (admin), notifications.
Future<void> showChannelMenu(BuildContext context, WidgetRef ref, SpaceItem s, RoomItem ch, Offset at) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  final admin = canManage(s);
  final index = s.channels.indexWhere((x) => x.roomId == ch.roomId);
  final action = await showAppMenu<_ChannelAction>(context, at, [
    if (ch.channel?.voice != true && ref.read(appWindowsProvider.notifier).available)
      AppMenuItem(_ChannelAction.window, l.windowOpenChat, icon: AppIcons.newWindow),
    AppMenuItem(_ChannelAction.media, l.chatMedia, icon: AppIcons.image),
    if (admin && index > 0) AppMenuItem(_ChannelAction.up, l.channelUp, icon: AppIcons.up),
    if (admin && index < s.channels.length - 1) AppMenuItem(_ChannelAction.down, l.channelDown, icon: AppIcons.down),
    if (admin) AppMenuItem(_ChannelAction.rename, l.channelRename, icon: AppIcons.edit),
    if (admin) AppMenuItem(_ChannelAction.access, l.channelAccess, icon: AppIcons.lock),
    muteMenuItem(_ChannelAction.mute, ch, l),
    if (admin) ...[
      const AppMenuItem.divider(),
      AppMenuItem(_ChannelAction.delete, l.deleteChannel, icon: AppIcons.delete, danger: true),
    ],
  ]);
  if (action == null || !context.mounted) return;
  try {
    switch (action) {
      case _ChannelAction.media:
        await showRoomMediaDialog(context, ref, ch);
      case _ChannelAction.window:
        openChatWindow(context, ref, ch);
      case _ChannelAction.up || _ChannelAction.down:
        final moves = reorderedPositions(s.channels, index, action == _ChannelAction.up ? -1 : 1);
        for (final MapEntry(key: id, value: pos) in moves.entries) {
          await c.moveChannel(channel: id, position: pos);
        }
      case _ChannelAction.rename:
        await showEditRoomDialog(context, ref, ch, l.channelRename);
      case _ChannelAction.access:
        await showChannelAccessDialog(context, ref, s, ch);
      case _ChannelAction.delete:
        await showDeleteRoomDialog(context, ref, ch);
      case _ChannelAction.mute:
        await switchMute(context, ref, ch, at);
    }
  } catch (e) {
    if (context.mounted) showError(context, e, api: {ErrorCode.forbidden: l.spaceAdminOnly});
  }
}
