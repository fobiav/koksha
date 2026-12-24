import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/messaging/avatars.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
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
  final c = ref.watch(clientProvider);
  return c?.refreshPerson(address: address);
});

/// Groups and servers in common with a person.
final commonRoomsProvider = FutureProvider.autoDispose.family<List<CommonRoom>, String>((ref, address) async {
  final c = ref.watch(clientProvider);
  return c == null ? const [] : c.commonRooms(address: address);
});

/// The name with a cake if it is their birthday today.
String nameWithBirthday(String name, String? birthday, L10n l) =>
    isBirthdayToday(birthday) ? l.birthdayToday(name) : name;

/// Person card: name, address, "online", birthday, note, groups and servers in
/// common.
Future<void> showPersonCard(BuildContext context, WidgetRef ref, String address) async {
  final l = L10n.of(context);
  await showAppDialog<void>(
    context,
    title: l.personCardTitle,
    width: 560,
    content: (_) => PersonCard(address: address),
    actions: (ctx) => [
      AppButton(label: l.close, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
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
    final common = ref.watch(commonRoomsProvider(address));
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
                  AppText.title(nameWithBirthday(name, birthday, l), maxLines: 2),
                  AddressText(address),
                  if (presence != null) AppText.caption(presence, maxLines: 1),
                ],
              ),
            ),
          ],
        ),
        const AppGap.m(),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (dm != null)
              AppButton(
                label: l.callStart,
                icon: AppIcons.call,
                onPressed: () => callRoom(context, ref, dm, onStart: Navigator.of(context).pop),
              ),
            if (contacts != null && !known)
              AppButton(
                label: l.contactsAdd,
                icon: AppIcons.personAdd,
                onPressed: () => showContactRequestDialog(context, ref, address, name),
              ),
            AppButton(
              label: l.personAliasNote,
              icon: AppIcons.note,
              onPressed: () async {
                await showPersonNoteDialog(context, ref, address);
                ref.invalidate(personProvider(address));
              },
            ),
            if (dm != null)
              Builder(
                builder: (context) => AppButton(
                  label: l.settingsSectionNotifications,
                  icon: dm.muted ? AppIcons.muted : AppIcons.unmuted,
                  onPressed: () {
                    final box = context.findRenderObject()! as RenderBox;
                    showMuteMenu(context, ref, dm, box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                  },
                ),
              ),
          ],
        ),
        if (birthday != null) ...[
          const AppGap.m(),
          AppText.caption(l.personBirthday),
          AppText(formatBirthday(birthday, l)),
        ],
        if (note != null && note.isNotEmpty) ...[const AppGap.m(), AppText.caption(l.personNoteLabel), AppText(note)],
        const AppGap.m(),
        AppText.caption(l.personCommon),
        switch (common) {
          _ when person?.hideCommon ?? false => AppText.muted(l.personCommonHidden),
          AsyncData(:final value) when value.isEmpty => AppText.muted(l.personCommonNone),
          AsyncData(:final value) => ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final r in value)
                  AppListTile(
                    dense: true,
                    leading: AppAvatar(
                      name: r.title,
                      seed: r.roomId,
                      size: 28,
                      image: ref.watch(avatarImageProvider(r.avatar)),
                    ),
                    title: r.title,
                    subtitle: r.kind == RoomKind.space ? l.personCommonSpace : l.personCommonGroup,
                    onTap: r.kind == RoomKind.group || r.kind == RoomKind.space
                        ? () {
                            Navigator.of(context).pop();
                            r.kind == RoomKind.space
                                ? openSpace(ref, r.roomId)
                                : ref.read(selectedRoomProvider.notifier).select(r.roomId);
                          }
                        : null,
                  ),
              ],
            ),
          ),
          AsyncError() => AppText.muted(l.personCommonFailed),
          _ => const Center(child: AppSpinner()),
        },
        if (dm != null) ...[const AppGap.m(), SharedMedia(roomId: dm.roomId)],
      ],
    );
  }
}
