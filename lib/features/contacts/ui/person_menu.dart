import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/members.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../calls/ui/call_actions.dart';
import '../../calls/ui/call_volume.dart';
import '../../chats/ui/secret_chat.dart';
import '../state/contacts_state.dart';
import 'contact_actions.dart';
import 'person_card.dart';
import 'person_note_dialog.dart';

enum _Do {
  write,
  call,
  secret,
  profile,
  note,
  showOnline,
  hideOnline,
  add,
  makeAdmin,
  removeAdmin,
  allowInvite,
  denyInvite,
  allowChannels,
  denyChannels,
  kick,
  remove,
  block,
  unblock,
}

/// The person menu, one for the whole app: from the timeline, member list,
/// call, contacts and profile. [room] is where they were pressed: in a group or
/// server an admin also sees roles and "Remove".
Future<void> showPersonMenu(
  BuildContext context,
  WidgetRef ref, {
  required String address,
  required String name,
  required Offset at,
  RoomItem? room,
}) async {
  final c = ref.read(clientProvider);
  if (c == null || address == c.me()) return;
  final l = L10n.of(context);

  // Channel roles are the roles of its server.
  final parent = room?.channel?.parent;
  final place = parent == null ? room : c.room(roomId: parent);
  final group = place != null && (place.kind == RoomKind.group || place.kind == RoomKind.space) ? place : null;
  MemberItem? member;
  if (group != null && group.myRole != Role.member) {
    try {
      final all = ref.read(membersProvider(group.roomId)).value ?? await c.members(roomId: group.roomId);
      member = all.where((m) => m.active && m.address == address).firstOrNull;
    } catch (_) {
      // The menu is needed without a connection too, just without member
      // management.
    }
    if (!context.mounted) return;
  }
  final owner = group?.myRole == Role.owner;
  final lower = member != null && member.role.index < group!.myRole.index;

  final contacts = ref.read(contactsProvider).value;
  final isContact = contacts?.contacts.any((p) => p.address == address) ?? false;
  final isBlocked = isPersonBlocked(ref, address);
  final asked = contacts?.outgoing.any((r) => r.person.address == address) ?? false;
  final privacy = ref.read(privacyProvider);
  final shown = privacy?.showOnlineAllow.contains(address.toLowerCase()) ?? false;

  final action = await showAppMenu<_Do>(context, at, [
    ...volumeItems(ref, l, address),
    AppMenuItem(_Do.write, l.contactsWrite, icon: AppIcons.chat),
    AppMenuItem(_Do.call, l.callStart, icon: AppIcons.call),
    AppMenuItem(_Do.profile, l.personCardTitle, icon: AppIcons.person),
    AppMenuItem(_Do.note, l.personAliasNote, icon: AppIcons.note),
    AppMenuItem(_Do.secret, l.secretStart, icon: AppIcons.lock),
    if (privacy != null && isContact)
      shown
          ? AppMenuItem(_Do.hideOnline, l.personHideOnline, icon: AppIcons.hideOnline)
          : AppMenuItem(_Do.showOnline, l.personShowOnline, icon: AppIcons.showOnline),
    if (contacts != null && !isContact && !isBlocked && !asked)
      AppMenuItem(_Do.add, l.contactsAdd, icon: AppIcons.personAdd),
    if (lower) ...[
      const AppMenuItem.divider(),
      if (owner)
        member.role == Role.admin
            ? AppMenuItem(_Do.removeAdmin, l.memberRemoveAdmin, icon: AppIcons.owner)
            : AppMenuItem(_Do.makeAdmin, l.memberMakeAdmin, icon: AppIcons.owner),
      if (group.kind == RoomKind.space && member.role == Role.member) ...[
        member.canInvite
            ? AppMenuItem(_Do.denyInvite, l.memberDenyInvite, icon: AppIcons.personAdd)
            : AppMenuItem(_Do.allowInvite, l.memberAllowInvite, icon: AppIcons.personAdd),
        member.canCreateChannels
            ? AppMenuItem(_Do.denyChannels, l.memberDenyChannels, icon: AppIcons.add)
            : AppMenuItem(_Do.allowChannels, l.memberAllowChannels, icon: AppIcons.add),
      ],
      AppMenuItem(
        _Do.kick,
        group.kind == RoomKind.space ? l.memberKickSpace : l.memberKickGroup,
        icon: AppIcons.exit,
        danger: true,
      ),
    ],
    const AppMenuItem.divider(),
    if (isContact) AppMenuItem(_Do.remove, l.contactsRemove, icon: AppIcons.delete, danger: true),
    blockMenuItem(isBlocked ? _Do.unblock : _Do.block, l, blocked: isBlocked),
  ]);
  if (action == null || !context.mounted) return;

  Future<void> manage(Future<void> Function(String roomId) run) async {
    final members = membersProvider(group!.roomId);
    try {
      await run(group.roomId);
      if (context.mounted) ref.invalidate(members);
    } catch (e) {
      if (context.mounted) showError(context, e, api: {ErrorCode.forbidden: l.spaceAdminOnly});
    }
  }

  switch (action) {
    case _Do.write:
      await writeToPerson(context, ref, address, name);
    case _Do.call:
      await callPerson(context, ref, address, name);
    case _Do.secret:
      await startSecretChat(context, ref, address);
    case _Do.profile:
      await showPersonCard(context, ref, address);
    case _Do.note:
      final list = ref.read(contactsProvider.notifier);
      await showPersonNoteDialog(context, ref, address);
      await list.reload();
    case _Do.showOnline || _Do.hideOnline:
      final a = address.toLowerCase();
      try {
        await savePrivacy(
          ref,
          showOnlineAllow: [...privacy!.showOnlineAllow.where((x) => x != a), if (action == _Do.showOnline) a],
        );
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    case _Do.add:
      await showContactRequestDialog(context, ref, address, name);
    case _Do.makeAdmin || _Do.removeAdmin:
      final role = action == _Do.makeAdmin ? Role.admin : Role.member;
      await manage((id) => c.setRole(roomId: id, user: address, role: role));
    case _Do.allowInvite || _Do.denyInvite:
      await manage((id) => c.setInviteRight(roomId: id, user: address, enabled: action == _Do.allowInvite));
    case _Do.allowChannels || _Do.denyChannels:
      await manage((id) => c.setChannelsRight(roomId: id, user: address, enabled: action == _Do.allowChannels));
    case _Do.kick:
      if (await _confirm(context, l.memberKickTitle, l.memberKickAsk(name, group!.title), l.memberKick)) {
        await manage((id) => c.removeMember(roomId: id, address: address));
      }
    case _Do.remove:
      await runContactAction(context, ref, (c) => c.removeContact(address: address));
    case _Do.block || _Do.unblock:
      await switchPersonBlock(context, ref, address: address, name: name, blocked: isBlocked);
  }
}

bool isPersonBlocked(WidgetRef ref, String address) =>
    ref.read(contactsProvider).value?.blocked.any((p) => p.address == address) ?? false;

/// "Block" or "Unblock" in the menu of a person or of the chat with them ([switchPersonBlock]).
AppMenuItem<T> blockMenuItem<T>(T action, L10n l, {required bool blocked}) => blocked
    ? AppMenuItem(action, l.contactsUnblock, icon: AppIcons.block)
    : AppMenuItem(action, l.contactsBlock, icon: AppIcons.block, danger: true);

/// Blocks the person after a question, or unblocks them at once.
Future<void> switchPersonBlock(
  BuildContext context,
  WidgetRef ref, {
  required String address,
  required String name,
  required bool blocked,
}) async {
  final l = L10n.of(context);
  if (!blocked && !await _confirm(context, l.contactsBlock, l.contactsBlockAsk(name), l.contactsBlock)) return;
  if (context.mounted) await runContactAction(context, ref, (c) => c.setBlocked(address: address, blocked: !blocked));
}

/// Call a person in a direct chat (it may not exist yet).
Future<void> callPerson(BuildContext context, WidgetRef ref, String address, String name) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  try {
    final id = await c.openDm(address: address);
    final room = c.room(roomId: id);
    if (room != null && context.mounted) await callRoom(context, ref, room);
  } catch (e) {
    if (context.mounted) showError(context, e, api: {ErrorCode.forbidden: L10n.of(context).contactsNeedAccept});
  }
}

Future<bool> _confirm(BuildContext context, String title, String text, String action) async =>
    await showAppDialog<bool>(
      context,
      title: title,
      content: (_) => AppText(text),
      actions: (ctx) => [
        AppButton(
          label: L10n.of(ctx).authCancel,
          variant: AppButtonVariant.ghost,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppButton(label: action, variant: AppButtonVariant.danger, onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    ) ??
    false;
