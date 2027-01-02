import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/messaging/avatars.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../ui/kit/kit.dart';

/// A person's avatar: the profile picture or a letter. With the "online" dot
/// unless turned off (`dot: false`) or replaced (`presence`).
class PersonAvatar extends ConsumerWidget {
  const PersonAvatar({
    super.key,
    required this.address,
    required this.name,
    this.size = 40,
    this.dot = true,
    this.presence,
  });

  final String address;
  final String name;
  final double size;
  final bool dot;
  final AppPresenceDot? presence;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seen = presence == null && dot ? ref.watch(presenceProvider(address)) : null;
    return AppAvatar(
      name: name,
      seed: address,
      size: size,
      image: ref.watch(personImageProvider(address)),
      color: ref.watch(personColorProvider(address)),
      presence: presence ?? presenceDot(seen),
      phone: onPhone(seen),
    );
  }
}

/// A chat avatar: the other person, the group picture, "Saved messages" or the
/// rounded square of a server with channels.
class RoomAvatar extends ConsumerWidget {
  const RoomAvatar({super.key, required this.room, required this.title, this.size = 40, this.dot = true});

  final RoomItem room;
  final String title;
  final double size;
  final bool dot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (room.kind == RoomKind.saved) return AppAvatar.icon(AppIcons.bookmark, size: size);
    if (room.peer case final peer? when room.kind == RoomKind.dm) {
      return PersonAvatar(address: peer, name: title, size: size, dot: dot);
    }
    final image = ref.watch(avatarImageProvider(room.avatar));
    return room.kind == RoomKind.space
        ? AppAvatar.square(name: title, seed: room.roomId, size: size, image: image)
        : AppAvatar(name: title, seed: room.roomId, size: size, image: image);
  }
}
