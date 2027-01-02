// Messaging of the current account: the only access point to the core client
// (`KokshaClient`). Features take the client and the stream of changes from
// here.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../accounts/accounts.dart';
import '../language.dart';
import '../log.dart';
import '../rust/bridge/account/types.dart' show SpaceCode;
import '../rust/bridge/api/client.dart';
import '../rust/bridge/client/types.dart';

export '../rust/bridge/account/types.dart' show SpaceCode;
export '../rust/bridge/api/client.dart' show KokshaClient, RoomKind, Role, ChannelInfo;
export '../rust/bridge/client/markup.dart' show MarkupSpan, SpanMention;
export '../rust/bridge/client/prefs.dart' show PersonNote;
export '../rust/bridge/client/types.dart';

/// App data folder (local account databases, file cache).
final dataDirProvider = FutureProvider<String>((ref) async => (await getApplicationSupportDirectory()).path);

/// Creating the client. Separate, so tests can put in their own.
typedef ClientFactory = KokshaClient Function(Session session, String dataDir);

final clientFactoryProvider = Provider<ClientFactory>(
  (ref) =>
      (session, dir) => KokshaClient.open(session: session, dataDir: dir),
);

/// The running client of the current account or `null` while there is no
/// account.
final clientProvider = Provider<KokshaClient?>((ref) {
  // The client is recreated only when the account or token changes, not the
  // name.
  ref.watch(currentSessionProvider.select((s) => (s?.address, s?.token)));
  final session = ref.read(currentSessionProvider);
  final dir = ref.watch(dataDirProvider).value;
  if (session == null || dir == null) return null;
  final client = ref.watch(clientFactoryProvider)(session, dir);
  ref.listen(l10nProvider, (_, l) => client.setDeletedName(name: l.accountDeletedName), fireImmediately: true);
  client.start();
  ref.onDispose(client.stop);
  return client;
});

/// An incoming change. Compared by reference: Riverpod skips equal values in a
/// row, but two equal changes are two changes.
class UpdateEvent {
  UpdateEvent(this.update);

  final ClientUpdate update;
}

/// Stream of changes of the current client.
final clientUpdatesProvider = StreamProvider<UpdateEvent>((ref) {
  final c = ref.watch(clientProvider);
  return c == null ? const Stream.empty() : c.updates().map(UpdateEvent.new);
});

/// Subscription to changes of a given kind.
void listenUpdates(Ref ref, bool Function(ClientUpdate u) where, void Function(ClientUpdate u) then) {
  ref.listen(clientUpdatesProvider, (_, next) {
    final u = next.value?.update;
    if (u != null && where(u)) then(u);
  });
}

/// State of the connection to the server.
class LinkNotifier extends Notifier<LinkState> {
  @override
  LinkState build() {
    ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.connection, (u) {
      final next = u.connection ?? state;
      if (next != state) appLog.add('Connection', next.name);
      state = next;
    });
    return LinkState.connecting;
  }
}

final linkStateProvider = NotifierProvider<LinkNotifier, LinkState>(LinkNotifier.new);

/// The open chat (shared by all sections: "Message" in contacts opens it).
class SelectedRoom extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(currentSessionProvider);
    // The chat was deleted or I was removed from it: close it.
    listenUpdates(ref, (u) => u.kind == UpdateKind.rooms || u.kind == UpdateKind.roomDeleted, (_) {
      final id = state;
      final c = ref.read(clientProvider);
      if (id == null || c == null) return;
      if (_seen == id && c.room(roomId: id) == null) state = null;
      if (c.room(roomId: id) != null) _seen = id;
    });
    return null;
  }

  /// A chat that was certainly in the list: a just created one may not have
  /// arrived yet.
  String? _seen;

  void select(String? roomId) {
    state = roomId;
    _seen = roomId != null && ref.read(clientProvider)?.room(roomId: roomId) != null ? roomId : null;
  }
}

final selectedRoomProvider = NotifierProvider<SelectedRoom, String?>(SelectedRoom.new);

/// A request to show a message in the chat timeline (a reply, a pinned one).
class JumpTarget extends Notifier<String?> {
  JumpTarget(this.roomId);

  final String roomId;

  @override
  String? build() => null;

  void go(String eventId) => state = eventId;

  /// The newest message, whatever it is.
  static const newest = '';
  void goToNewest() => state = newest;
  void done() => state = null;
}

final jumpProvider = NotifierProvider.family<JumpTarget, String?, String>(JumpTarget.new);

/// Rooms with several members and roles: a group, a server with channels, a
/// channel.
extension RoomKindShared on RoomKind {
  bool get shared => this == RoomKind.group || this == RoomKind.space || this == RoomKind.channel;
}

/// An invite to a server with channels from the link that opened the app: the
/// "Servers" section asks whether to join and clears it.
class PendingSpaceInvite extends Notifier<SpaceCode?> {
  @override
  SpaceCode? build() {
    ref.watch(currentSessionProvider);
    return null;
  }

  void set(SpaceCode? v) => state = v;
}

final pendingSpaceInviteProvider = NotifierProvider<PendingSpaceInvite, SpaceCode?>(PendingSpaceInvite.new);

/// A personal invite from a link: whose and the code. The main screen asks
/// whether to add the person to contacts and clears it.
class PendingFriendInvite extends Notifier<({String from, String code})?> {
  @override
  ({String from, String code})? build() {
    ref.watch(currentSessionProvider);
    return null;
  }

  void set(({String from, String code})? v) => state = v;
}

final pendingFriendInviteProvider = NotifierProvider<PendingFriendInvite, ({String from, String code})?>(
  PendingFriendInvite.new,
);
