import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/messaging/avatars.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../core/remembered.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../calls/ui/call_actions.dart';
import '../../chats/state/chats_state.dart';
import '../../chats/ui/room_list.dart';
import '../../chats/ui/secret_chat.dart';
import '../../chats/ui/shared_media.dart';
import '../../spaces/ui/space_dialogs.dart' show openSpace;
import '../state/contacts_state.dart';
import 'address_text.dart';
import 'contact_actions.dart';
import 'person_avatar.dart';
import 'person_note_dialog.dart';

/// A person with a fresh profile (name, birthday).
final personProvider = FutureProvider.autoDispose.family<Person?, String>((ref, address) async {
  ref.remembered();
  final c = ref.watch(clientProvider);
  return c?.refreshPerson(address: address);
});

/// Groups and servers in common with a person.
final commonRoomsProvider = FutureProvider.autoDispose.family<List<CommonRoom>, String>((ref, address) async {
  ref.remembered();
  final c = ref.watch(clientProvider);
  return c == null ? const [] : c.commonRooms(address: address);
});

/// The name with a cake if it is their birthday today.
String nameWithBirthday(String name, String? birthday, L10n l) =>
    isBirthdayToday(birthday) ? l.birthdayToday(name) : name;

/// Person card: name, address, "online", what can be done, birthday, note and the media of the chat.
Future<void> showPersonCard(BuildContext context, WidgetRef ref, String address) async {
  final l = L10n.of(context);
  await shortly([ref.read(personProvider(address).future), ref.read(commonRoomsProvider(address).future)]);
  if (!context.mounted) return;
  await showAppDialog<void>(
    context,
    title: l.personCardTitle,
    width: 560,
    content: (_) => PersonCard(address: address),
    actions: (ctx) => [
      AppButton(
        label: l.secretStart,
        icon: AppIcons.lock,
        variant: AppButtonVariant.ghost,
        onPressed: () {
          Navigator.of(ctx).pop();
          startSecretChat(context, ref, address);
        },
      ),
      AppButton(
        label: l.contactsWrite,
        icon: AppIcons.chat,
        onPressed: () {
          Navigator.of(ctx).pop();
          writeToPerson(context, ref, address, ref.read(clientProvider)?.personNote(address: address).alias ?? address);
        },
      ),
    ],
  );
}

class PersonCard extends ConsumerWidget {
  const PersonCard({super.key, required this.address});

  final String address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final person = ref.watch(personProvider(address)).value;
    final common = person?.hideCommon ?? false ? null : ref.watch(commonRoomsProvider(address)).value?.length;
    final phone = context.tokens.touch;
    final presence = presenceText(ref.watch(presenceProvider(address)), l);
    final note = ref.read(clientProvider)?.personNote(address: address).note;
    final name = person?.displayName ?? address;
    final birthday = person?.birthday;
    final contacts = ref.watch(contactsProvider).value;
    final known =
        address == ref.read(clientProvider)?.me() ||
        (contacts?.contacts.any((p) => p.address == address) ?? false) ||
        (contacts?.outgoing.any((r) => r.person.address == address) ?? false);
    final dm = ref.watch(roomsProvider).where((r) => r.kind == RoomKind.dm && r.peer == address).firstOrNull;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            PersonAvatar(address: address, name: name, size: 80),
            const AppGap.m(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AddressText(address, name: AppText.title(nameWithBirthday(name, birthday, l), maxLines: 2)),
                  if (presence != null) AppText.caption(presence, maxLines: 1),
                ],
              ),
            ),
          ],
        ),
        const AppGap.l(),
        AppActionTiles([
          AppActionTile(
            icon: AppIcons.call,
            label: l.callStart,
            onTap: dm == null ? null : (_) => callRoom(context, ref, dm, onStart: Navigator.of(context).pop),
          ),
          AppActionTile(
            icon: dm?.muted ?? false ? AppIcons.muted : AppIcons.unmuted,
            label: phone ? l.personTileSound : l.settingsSectionNotifications,
            onTap: dm == null ? null : (tile) => showMuteMenu(context, ref, dm, tile.bottomLeft),
          ),
          AppActionTile(
            icon: AppIcons.group,
            label: phone ? l.personTileCommonShort : l.personTileCommon,
            count: common,
            onTap: (_) => showCommonRooms(context, address, name),
          ),
          AppActionTile(
            icon: AppIcons.note,
            label: l.personNoteLabel,
            onTap: (_) async {
              await showPersonNoteDialog(context, ref, address);
              ref.invalidate(personProvider(address));
            },
          ),
        ]),
        if (contacts != null && !known) ...[
          const AppGap.s(),
          AppButton(
            label: l.contactsAdd,
            icon: AppIcons.personAdd,
            onPressed: () => showContactRequestDialog(context, ref, address, name),
          ),
        ],
        if (birthday != null || (note != null && note.isNotEmpty)) ...[
          const AppGap.l(),
          AppFacts([
            if (birthday != null) (l.personBirthday, formatBirthday(birthday, l)),
            if (note != null && note.isNotEmpty) (l.personNoteMine, note),
          ]),
        ],
        if (dm != null) ...[const AppGap.l(), SharedMedia(roomId: dm.roomId)],
      ],
    );
  }
}

/// Groups and servers in common with a person, in a window of their own.
Future<void> showCommonRooms(BuildContext context, String address, String name) => showAppDialog<void>(
  context,
  title: L10n.of(context).personCommonWith(name),
  width: 400,
  content: (_) => _CommonRooms(address),
);

class _CommonRooms extends ConsumerWidget {
  const _CommonRooms(this.address);

  final String address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    if (ref.watch(personProvider(address)).value?.hideCommon ?? false) return AppText.muted(l.personCommonHidden);
    return switch (ref.watch(commonRoomsProvider(address))) {
      AsyncData(:final value) when value.isEmpty => AppText.muted(l.personCommonNone),
      AsyncData(:final value) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in value)
            AppListTile(
              leading: AppAvatar(
                name: r.title,
                seed: r.roomId,
                size: 40,
                image: ref.watch(avatarImageProvider(r.avatar)),
              ),
              title: r.title,
              subtitle: r.kind == RoomKind.space ? l.personCommonSpace : l.personCommonGroup,
              onTap: () {
                // Both this window and the one of the person.
                Navigator.of(context)
                  ..pop()
                  ..pop();
                r.kind == RoomKind.space
                    ? openSpace(ref, r.roomId)
                    : ref.read(selectedRoomProvider.notifier).select(r.roomId);
              },
            ),
        ],
      ),
      AsyncError() => AppText.muted(l.personCommonFailed),
      _ => const Center(child: AppSpinner()),
    };
  }
}
