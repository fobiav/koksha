// State of the "Servers" section: servers with channels from the core and which
// one is open.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/messaging/messaging.dart';

/// Servers with channels (from the local database, updated by events).
class SpacesController extends Notifier<List<SpaceItem>> {
  @override
  List<SpaceItem> build() {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.rooms, (_) => _reload());
    return c == null ? const [] : _read(c);
  }

  List<SpaceItem> _read(KokshaClient c) {
    try {
      return c.spaces();
    } catch (_) {
      return state;
    }
  }

  void _reload() {
    final c = ref.read(clientProvider);
    if (c != null) state = _read(c);
  }
}

final spacesProvider = NotifierProvider<SpacesController, List<SpaceItem>>(SpacesController.new);

/// Unread in all servers: the number on the section badge.
final spacesUnreadProvider = Provider<int>((ref) => ref.watch(spacesProvider).fold(0, (sum, s) => sum + s.unread));

/// The server open in the side panel; `null` for the list of servers. Opening a
/// channel (from a notification or search) opens its server too.
class SelectedSpace extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(currentSessionProvider);
    ref.listen(selectedRoomProvider, (_, roomId) {
      final parent = roomId == null ? null : ref.read(clientProvider)?.room(roomId: roomId)?.channel?.parent;
      if (parent != null) state = parent;
    });
    return null;
  }

  void select(String? spaceId) => state = spaceId;
}

final selectedSpaceProvider = NotifierProvider<SelectedSpace, String?>(SelectedSpace.new);

/// The open server with a fresh list of channels.
final openSpaceProvider = Provider<SpaceItem?>((ref) {
  final id = ref.watch(selectedSpaceProvider);
  return ref.watch(spacesProvider).where((s) => s.space.roomId == id).firstOrNull;
});

/// Whether the server can be managed: creating channels, inviting, renaming.
bool canManage(SpaceItem s) => s.space.myRole != Role.member;
