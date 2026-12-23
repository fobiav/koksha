// Members of a group or a server with channels.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'messaging.dart';

/// Room members (active ones only). Read again when their number changes: room
/// list events come with every message.
final membersProvider = FutureProvider.autoDispose.family<List<MemberItem>, String>((ref, roomId) async {
  final c = ref.watch(clientProvider);
  if (c == null) return const [];
  final count = c.room(roomId: roomId)?.memberCount;
  listenUpdates(ref, (u) => u.kind == UpdateKind.rooms, (_) {
    if (c.room(roomId: roomId)?.memberCount != count) ref.invalidateSelf();
  });
  return [
    for (final m in await c.members(roomId: roomId))
      if (m.active) m,
  ];
});
