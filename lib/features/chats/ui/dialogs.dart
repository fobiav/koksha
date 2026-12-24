import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/members.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/state/contacts_state.dart';
import '../../contacts/ui/avatar_picker.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../contacts/ui/person_card.dart';
import '../../contacts/ui/person_menu.dart';
import '../state/chats_state.dart';
import 'shared_media.dart';
import 'texts.dart';

/// New group: a name and members from contacts.
Future<void> showNewGroupDialog(BuildContext context, WidgetRef ref) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  List<Person> contacts;
  try {
    contacts = (await c.contacts()).contacts;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return;
  }
  if (!context.mounted) return;
  final name = TextEditingController();
  final chosen = <String>{};
  Uint8List? image;
  final roomId = await showAppDialog<String>(
    context,
    owned: [name],
    title: l.groupNew,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AvatarField(image: image, onChanged: (v) => setState(() => image = v)),
          const AppGap.m(),
          AppTextField(controller: name, label: l.groupName, autofocus: true),
          const AppGap.m(),
          AppText.muted(contacts.isEmpty ? l.groupNoContacts : l.groupPick),
          ContactChecklist(contacts: contacts, chosen: chosen),
        ],
      ),
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.groupCreate,
        variant: AppButtonVariant.primary,
        onPressed: () async {
          if (name.text.trim().isEmpty) return;
          try {
            final id = await c.createGroup(name: name.text, members: chosen.toList());
            if (image case final i?) await c.setRoomAvatar(roomId: id, image: i);
            if (ctx.mounted) Navigator.of(ctx).pop(id);
          } catch (e) {
            if (ctx.mounted) showError(ctx, e, api: {ErrorCode.forbidden: l.groupCantAdd});
          }
        },
      ),
    ],
  );
  if (roomId != null) ref.read(selectedRoomProvider.notifier).select(roomId);
}

/// Contacts with checkboxes: the ticked ones are collected in [chosen].
class ContactChecklist extends StatefulWidget {
  const ContactChecklist({super.key, required this.contacts, required this.chosen});

  final List<Person> contacts;
  final Set<String> chosen;

  @override
  State<ContactChecklist> createState() => _ContactChecklistState();
}

class _ContactChecklistState extends State<ContactChecklist> {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final p in widget.contacts)
        AppCheckbox(
          value: widget.chosen.contains(p.address),
          label: p.displayName,
          leading: PersonAvatar(address: p.address, name: p.displayName, size: 28, dot: false),
          onChanged: (v) => setState(() => v ? widget.chosen.add(p.address) : widget.chosen.remove(p.address)),
        ),
    ],
  );
}

/// Name and picture of a group or server (a channel has only a name).
Future<void> showEditRoomDialog(BuildContext context, WidgetRef ref, RoomItem room, String title) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  final name = TextEditingController(text: room.title);
  final square = room.kind == RoomKind.space;
  Uint8List? image;
  var removed = false;
  await showAppDialog<void>(
    context,
    owned: [name],
    title: title,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (room.kind != RoomKind.channel) ...[
            AvatarField(
              image: image,
              current: removed || room.avatar == null ? null : RoomAvatar(room: room, title: room.title, size: 56),
              square: square,
              onChanged: (v) => setState(() {
                image = v;
                removed = v == null;
              }),
            ),
            const AppGap.m(),
          ],
          AppTextField(
            controller: name,
            label: room.kind == RoomKind.group ? l.groupName : l.spaceName,
            autofocus: true,
          ),
        ],
      ),
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.channelSave,
        variant: AppButtonVariant.primary,
        onPressed: () async {
          final text = name.text.trim();
          if (text.isEmpty) return;
          try {
            if (text != room.title) await c.renameGroup(roomId: room.roomId, name: text);
            if (image != null || (removed && room.avatar != null)) {
              await c.setRoomAvatar(roomId: room.roomId, image: image);
            }
            if (ctx.mounted) Navigator.of(ctx).pop();
          } catch (e) {
            if (ctx.mounted) showError(ctx, e, api: {ErrorCode.forbidden: l.spaceAdminOnly});
          }
        },
      ),
    ],
  );
}

/// Members of a group, server or channel: roles, the person menu, adding from
/// contacts (to a group), leaving.
Future<void> showMembersDialog(BuildContext context, WidgetRef ref, RoomItem room) async {
  final l = L10n.of(context);
  // People join channels and servers by an invite link; one does not leave a
  // single channel.
  final canLeave = room.kind != RoomKind.channel;
  await showAppDialog<void>(
    context,
    title: l.membersTitle,
    content: (_) => _Members(room: room),
    actions: (ctx) => [
      if (canLeave)
        AppButton(
          label: room.kind == RoomKind.space ? l.spaceLeave : l.groupLeave,
          variant: AppButtonVariant.danger,
          icon: AppIcons.exit,
          onPressed: () async {
            if (await confirmLeaveGroup(ctx, ref, room) && ctx.mounted) Navigator.of(ctx).pop();
          },
        ),
      AppButton(label: l.close, onPressed: () => Navigator.of(ctx).pop()),
    ],
  );
}

/// Ask and leave the group (or server); `true` if left.
Future<bool> confirmLeaveGroup(BuildContext context, WidgetRef ref, RoomItem room) async {
  final c = ref.read(clientProvider);
  if (c == null) return false;
  final l = L10n.of(context);
  final selected = ref.read(selectedRoomProvider.notifier);
  final space = room.kind == RoomKind.space;
  final ok = await showAppDialog<bool>(
    context,
    title: space ? l.spaceLeave : l.groupLeave,
    content: (_) => AppText(space ? l.spaceLeaveAsk(room.title) : l.groupLeaveAsk(room.title)),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop(false)),
      AppButton(
        label: space ? l.spaceLeave : l.groupLeave,
        variant: AppButtonVariant.danger,
        icon: AppIcons.exit,
        onPressed: () => Navigator.of(ctx).pop(true),
      ),
    ],
  );
  if (ok != true) return false;
  try {
    await c.removeMember(roomId: room.roomId, address: c.me());
    selected.select(null);
    await c.refreshRooms();
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

class _Members extends ConsumerWidget {
  const _Members({required this.room});

  final RoomItem room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final c = ref.watch(clientProvider);
    final data = ref.watch(membersProvider(room.roomId));
    final members = data.value;
    if (members == null) {
      return data.hasError ? AppText.muted(describeError(data.error!, l)) : const Center(child: AppSpinner());
    }
    final me = c?.me();
    final inRoom = {for (final m in members) m.address};
    final addable = [
      if (room.kind == RoomKind.group)
        for (final p in ref.watch(contactsProvider).value?.contacts ?? const <Person>[])
          if (!inRoom.contains(p.address)) p,
    ];
    void menu(MemberItem m, Offset at) =>
        showPersonMenu(context, ref, address: m.address, name: m.displayName, at: at, room: room);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in members)
          AppListTile(
            dense: true,
            leading: PersonAvatar(address: m.address, name: m.displayName, size: 32),
            title: m.address == me ? l.membersYou(m.displayName) : m.displayName,
            subtitle: m.address,
            onTap: m.address == me ? null : () => showPersonCard(context, ref, m.address),
            onMenu: m.address == me ? null : (at) => menu(m, at),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                AppText.caption(switch (m.role) {
                  Role.owner => l.roleOwner,
                  Role.admin => l.roleAdmin,
                  Role.member when room.kind == RoomKind.space => [
                    if (m.canInvite) l.roleInviter,
                    if (m.canCreateChannels) l.roleChannelMaker,
                  ].join(', '),
                  Role.member => '',
                }),
                if (m.address != me)
                  Builder(
                    builder: (bctx) => AppIconButton(
                      icon: AppIcons.more,
                      tooltip: l.contactsMore,
                      onPressed: () {
                        final box = bctx.findRenderObject()! as RenderBox;
                        menu(m, box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                      },
                    ),
                  ),
              ],
            ),
          ),
        if (addable.isNotEmpty) ...[
          const AppGap.m(),
          AppText.heading(l.membersAdd),
          for (final p in addable)
            AppListTile(
              dense: true,
              leading: PersonAvatar(address: p.address, name: p.displayName, size: 32, dot: false),
              title: p.displayName,
              trailing: AppIconButton(
                icon: AppIcons.personAdd,
                tooltip: l.membersAdd,
                onPressed: () async {
                  try {
                    await c?.addMember(roomId: room.roomId, address: p.address);
                    if (context.mounted) ref.invalidate(membersProvider(room.roomId));
                  } catch (e) {
                    if (context.mounted) showError(context, e, api: {ErrorCode.forbidden: l.groupCantAdd});
                  }
                },
              ),
            ),
        ],
        if (room.kind == RoomKind.group) ...[const AppGap.l(), SharedMedia(roomId: room.roomId)],
      ],
    );
  }
}

/// Forward messages to one or several chats, in order; their authors can be
/// hidden.
Future<void> showForwardDialog(BuildContext context, WidgetRef ref, List<String> eventIds) async {
  final c = ref.read(clientProvider);
  if (c == null || eventIds.isEmpty) return;
  final l = L10n.of(context);
  final rooms = ref.read(roomsProvider);
  final chosen = <String>{};
  var hideAuthor = false;
  final search = TextEditingController();
  final send = ValueNotifier(0);
  final ok = await showAppDialog<bool>(
    context,
    owned: [search, send],
    title: l.msgForwardTitle,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final q = search.text.trim().toLowerCase();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: search,
              hint: l.msgForwardSearch,
              round: true,
              autofocus: true,
              onChanged: (_) => setState(() {}),
            ),
            const AppGap.s(),
            AppCheckbox(value: hideAuthor, label: l.msgForwardHide, onChanged: (v) => setState(() => hideAuthor = v)),
            const AppDivider(),
            for (final r in rooms)
              if (q.isEmpty || roomTitle(r, l).toLowerCase().contains(q))
                AppCheckbox(
                  value: chosen.contains(r.roomId),
                  label: roomTitle(r, l),
                  leading: RoomAvatar(room: r, title: roomTitle(r, l), size: 28, dot: false),
                  onChanged: (v) {
                    setState(() => v ? chosen.add(r.roomId) : chosen.remove(r.roomId));
                    send.value = chosen.length;
                  },
                ),
          ],
        );
      },
    ),
    actions: (ctx) => [
      AppButton(label: l.authCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      ValueListenableBuilder(
        valueListenable: send,
        builder: (_, n, _) => AppButton(
          label: n > 1 ? l.msgForwardSend(n) : l.msgForward,
          variant: AppButtonVariant.primary,
          onPressed: n == 0 ? null : () => Navigator.of(ctx).pop(true),
        ),
      ),
    ],
  );
  if (ok != true || !context.mounted) return;
  try {
    for (final id in chosen) {
      c.forwardMessages(hideAuthor: hideAuthor, roomId: id, eventIds: eventIds);
    }
    showAppToast(context, l.msgForwarded, tone: AppStatusTone.success);
  } catch (e) {
    showError(context, e);
  }
}
