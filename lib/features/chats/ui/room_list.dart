import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/prefs.dart';
import '../../../core/messaging/secret.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../contacts/state/contacts_state.dart';
import '../../contacts/ui/contact_actions.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../contacts/ui/person_card.dart';
import '../../contacts/ui/person_menu.dart';
import '../../settings/ui/storage_panel.dart';
import '../../windows/ui/chat_window.dart';
import '../state/chats_state.dart';
import 'delete_room.dart';
import 'dialogs.dart';
import 'secret_chat.dart';
import 'shared_media.dart';
import 'texts.dart';

enum _RoomAction {
  media,
  info,
  window,
  peek,
  edit,
  pin,
  unpin,
  mute,
  markUnread,
  markRead,
  storage,
  secret,
  block,
  leave,
  delete,
}

bool _canBeSecret(RoomItem r) => r.kind == RoomKind.dm && r.peer != null && !r.archived && !r.peerDeleted;

/// Whether somebody can be called in the room: its notifications have more choices.
bool _withMentions(RoomItem r) => r.kind != RoomKind.dm && r.kind != RoomKind.saved;

/// Notifications in the menu of a chat, a channel or a server (`switchMute`).
AppMenuItem<T> muteMenuItem<T>(T action, RoomItem r, L10n l) => _withMentions(r)
    ? AppMenuItem(action, l.settingsSectionNotifications, icon: r.muted ? AppIcons.muted : AppIcons.unmuted)
    : r.muted
    ? AppMenuItem(action, l.roomUnmute, icon: AppIcons.unmuted)
    : AppMenuItem(action, l.roomMute, icon: AppIcons.muted);

/// Chat menu: in a separate window, pin, mute, mark (un)read. `info` adds
/// "Profile" or "About the group" (the "⋯" menu in the chat header). These
/// settings are shared by all devices of the account.
Future<void> showRoomMenu(BuildContext context, WidgetRef ref, RoomItem r, Offset at, {bool info = false}) async {
  final l = L10n.of(context);
  final c = ref.read(clientProvider);
  if (c == null) return;
  final unread = r.unread > 0 || r.markedUnread;
  final blocked = r.peer != null && isPersonBlocked(ref, r.peer!);
  final action = await showAppMenu<_RoomAction>(context, at, [
    unread
        ? AppMenuItem(_RoomAction.markRead, l.roomMarkRead, icon: AppIcons.markRead)
        : AppMenuItem(_RoomAction.markUnread, l.roomMarkUnread, icon: AppIcons.markUnread),
    r.pinned
        ? AppMenuItem(_RoomAction.unpin, l.roomUnpin, icon: AppIcons.pin)
        : AppMenuItem(_RoomAction.pin, l.roomPin, icon: AppIcons.pin),
    muteMenuItem(_RoomAction.mute, r, l),
    if (r.kind != RoomKind.saved) AppMenuItem(_RoomAction.peek, l.roomPeek, icon: AppIcons.hideOnline),
    if (ref.read(appWindowsProvider.notifier).available)
      AppMenuItem(_RoomAction.window, l.windowOpenChat, icon: AppIcons.newWindow),
    if (r.kind == RoomKind.saved) AppMenuItem(_RoomAction.media, l.chatMedia, icon: AppIcons.image),
    AppMenuItem(_RoomAction.storage, l.roomStorage, icon: AppIcons.backup),
    if (_canBeSecret(r)) AppMenuItem(_RoomAction.secret, l.secretStart, icon: AppIcons.lock),
    if (info || r.kind == RoomKind.group) ...[
      const AppMenuItem.divider(),
      AppMenuItem(
        _RoomAction.info,
        r.kind == RoomKind.group ? l.roomInfo : l.personInfo,
        icon: r.kind == RoomKind.group ? AppIcons.group : AppIcons.person,
      ),
      if (r.kind == RoomKind.group && r.myRole != Role.member)
        AppMenuItem(_RoomAction.edit, l.groupEdit, icon: AppIcons.edit),
    ],
    if (r.kind != RoomKind.saved) const AppMenuItem.divider(),
    if (r.kind == RoomKind.dm && r.peer != null && !r.peerDeleted)
      blockMenuItem(_RoomAction.block, l, blocked: blocked),
    if (r.kind == RoomKind.group) AppMenuItem(_RoomAction.leave, l.groupLeave, icon: AppIcons.exit, danger: true),
    if (canDeleteRoom(r))
      AppMenuItem(
        _RoomAction.delete,
        r.kind == RoomKind.group ? l.deleteGroup : l.deleteChat,
        icon: AppIcons.delete,
        danger: true,
      ),
  ]);
  if (action == null || !context.mounted) return;
  try {
    switch (action) {
      case _RoomAction.info:
        if (r.kind == RoomKind.group) {
          await showMembersDialog(context, ref, r);
        } else if (r.peer != null) {
          await showPersonCard(context, ref, r.peer!);
        }
      case _RoomAction.media:
        await showRoomMediaDialog(context, ref, r);
      case _RoomAction.secret:
        await startSecretChat(context, ref, r.peer!);
      case _RoomAction.block:
        await switchPersonBlock(context, ref, address: r.peer!, name: r.title, blocked: blocked);
      case _RoomAction.storage:
        await showServerFilesDialog(context, ref, roomId: r.roomId);
      case _RoomAction.peek:
        ref.read(peekRoomProvider.notifier).open(r.roomId);
      case _RoomAction.edit:
        await showEditRoomDialog(context, ref, r, l.groupEdit);
      case _RoomAction.leave:
        await confirmLeaveGroup(context, ref, r);
      case _RoomAction.delete:
        await showDeleteRoomDialog(context, ref, r);
      case _RoomAction.window:
        openChatWindow(context, ref, r);
      case _RoomAction.pin || _RoomAction.unpin:
        await c.setPinned(roomId: r.roomId, pinned: action == _RoomAction.pin);
      case _RoomAction.mute:
        await switchMute(context, ref, r, at);
      case _RoomAction.markUnread:
        await c.setMarkedUnread(roomId: r.roomId, unread: true);
      case _RoomAction.markRead:
        if (r.last == null || r.unread == 0) {
          await c.setMarkedUnread(roomId: r.roomId, unread: false);
        } else {
          final items = await c.timeline(roomId: r.roomId);
          final last = items.items.where((i) => i.state == SendState.sent).lastOrNull;
          if (last != null) await c.markRead(roomId: r.roomId, eventId: last.id);
        }
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Turns notifications on, or asks for how long to turn them off; where people are called, asks
/// about that too.
Future<void> switchMute(BuildContext context, WidgetRef ref, RoomItem r, Offset at) async {
  if (!r.muted || _withMentions(r)) return showMuteMenu(context, ref, r, at);
  try {
    await ref.read(clientProvider)?.setMuted(roomId: r.roomId);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// How long to mute the chat (or unmute it), and whether mentions in it notify.
Future<void> showMuteMenu(BuildContext context, WidgetRef ref, RoomItem r, Offset at) async {
  final l = L10n.of(context);
  final c = ref.read(clientProvider);
  if (c == null) return;
  const hour = 3600 * 1000;
  const on = -1, mentionsMe = -2, mentionsAll = -3;
  final until = await showAppMenu<int>(context, at, [
    if (r.muted) AppMenuItem(on, l.roomUnmute, icon: AppIcons.unmuted),
    AppMenuItem(hour, l.roomMuteHour),
    AppMenuItem(8 * hour, l.roomMute8h),
    AppMenuItem(24 * hour, l.roomMuteDay),
    AppMenuItem(0, l.roomMuteForever),
    if (_withMentions(r)) ...[
      const AppMenuItem.divider(),
      AppMenuItem(mentionsMe, l.roomMentionsMe, selected: !r.mentionsQuiet),
      AppMenuItem(mentionsAll, l.roomMentionsAll, selected: !r.groupMentionsQuiet),
    ],
  ]);
  if (until == null) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  try {
    if (until == mentionsMe || until == mentionsAll) {
      final group = until == mentionsAll;
      await c.setMentionsQuiet(
        roomId: r.roomId,
        group: group,
        quiet: !(group ? r.groupMentionsQuiet : r.mentionsQuiet),
      );
      return;
    }
    await c.setMuted(roomId: r.roomId, until: until == on ? null : (until == 0 ? 0 : now + until));
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Open "Saved messages" (the room is created on the first opening).
Future<void> openSaved(BuildContext context, WidgetRef ref) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  try {
    ref.read(selectedRoomProvider.notifier).select(await c.savedRoom());
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// The menu of "Saved messages" that have not been opened yet.
Future<void> _savedMenu(BuildContext context, WidgetRef ref, Offset at) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  try {
    final room = c.room(roomId: await c.savedRoom());
    if (room != null && context.mounted) await showRoomMenu(context, ref, room, at);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Chats in the side panel: "Saved messages" first until they are unpinned, then
/// secret ones and the rest.
class RoomList extends ConsumerWidget {
  const RoomList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final rooms = ref.watch(roomsProvider);
    final saved = rooms.where((r) => r.kind == RoomKind.saved).firstOrNull;
    final requests = ref.watch(contactsProvider).value?.incoming ?? const <RequestItem>[];
    final savedFirst = saved?.pinned ?? true;
    final open = ref.watch(selectedRoomProvider);
    // A direct chat where nobody has written is seen only while it is open or has a draft.
    bool shown(RoomItem r) =>
        !r.unused ||
        r.pinned ||
        r.markedUnread ||
        r.roomId == open ||
        ref.watch(draftProvider(r.roomId)).trim().isNotEmpty;
    final others = [
      for (final r in rooms)
        if ((r.kind != RoomKind.saved || !savedFirst) && shown(r)) r,
    ];

    return ListView(
      // On a phone the last chat is not under the round button.
      // scale: the height of the button
      padding: t.touch ? EdgeInsets.only(bottom: 56 + 2 * t.space.l) : AppLitRow.around(t, t.space.s),
      children: [
        // In the strip their number is on the menu.
        if (!AppStrip.of(context))
          for (final r in requests)
            ContactRequestCard(
              r,
              key: ValueKey('request:${r.id}'),
              avatar: PersonAvatar(address: r.person.address, name: r.person.displayName, size: 40, dot: false),
            ),
        if (saved != null && savedFirst)
          RoomRow(saved)
        else if (saved == null)
          AppChatRow(
            avatar: AppAvatar.icon(AppIcons.bookmark, size: AppChatRow.avatarSize(context)),
            title: l.chatSaved,
            preview: l.chatSavedHint,
            pinned: true,
            onTap: () => openSaved(context, ref),
            onMenu: (at) => _savedMenu(context, ref, at),
          ),
        const SecretChatTiles(),
        for (final r in others) RoomRow(r),
        if (!AppStrip.of(context) && others.every((r) => r.kind == RoomKind.saved))
          Padding(
            padding: EdgeInsets.all(t.space.xl),
            child: AppText.muted(l.chatsEmpty, align: TextAlign.center),
          ),
      ],
    );
  }
}

/// The row of one chat.
class RoomRow extends ConsumerWidget {
  const RoomRow(this.room, {super.key});

  final RoomItem room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final r = room;
    final title = roomTitle(r, l);
    final last = r.last;
    final secret = ref.watch(selectedSecretProvider) != null;
    final selected = !secret && r.roomId == ref.watch(selectedRoomProvider);
    // An unfinished message is shown until the person returns to the chat.
    final draft = selected ? '' : ref.watch(draftProvider(r.roomId)).trim();
    return AppChatRow(
      avatar: RoomAvatar(room: r, title: title, size: AppChatRow.avatarSize(context)),
      title: title,
      titleIcon: r.archived
          ? AppIcons.archive
          : r.kind == RoomKind.group
          ? AppIcons.group
          : null,
      previewLabel: draft.isEmpty ? null : l.draftLabel,
      preview: draft.isEmpty ? lastPreview(r, l) : draft.replaceAll('\n', ' '),
      time: last == null ? null : formatShortDate(last.ts, l),
      ticks: last != null && last.mine && r.kind != RoomKind.saved && last.kind == ItemKind.message
          ? (last.read ? AppIcons.readByOthers : AppIcons.sent)
          : null,
      pinned: r.pinned || r.kind == RoomKind.saved,
      muted: r.muted,
      unread: r.unread,
      markedUnread: r.markedUnread,
      called: r.mentioned ? l.mentionedYou : null,
      selected: selected,
      onTap: () => ref.read(selectedRoomProvider.notifier).select(r.roomId),
      onMenu: (at) => showRoomMenu(context, ref, r, at),
    );
  }
}
