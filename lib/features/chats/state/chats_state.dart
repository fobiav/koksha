// State of the "Chats" section: the room list, the timeline of the open chat,
// who is typing, reply and edit in the message field.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/messaging/messaging.dart';

/// Chat list (from the local database, updated by events).
class RoomsController extends Notifier<List<RoomItem>> {
  @override
  List<RoomItem> build() {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.rooms, (_) => _reload());
    return c == null ? const [] : _read(c);
  }

  List<RoomItem> _read(KokshaClient c) {
    try {
      return c.rooms();
    } catch (_) {
      return state;
    }
  }

  void _reload() {
    final c = ref.read(clientProvider);
    if (c != null) state = _read(c);
  }
}

final roomsProvider = NotifierProvider<RoomsController, List<RoomItem>>(RoomsController.new);

/// Timeline: events in ascending order, whether there are earlier ones, whether
/// loading is going on.
class TimelineState {
  const TimelineState({this.items = const [], this.hasMore = true, this.loadingMore = false});

  final List<TimelineItem> items;
  final bool hasMore;
  final bool loadingMore;

  TimelineState copyWith({List<TimelineItem>? items, bool? hasMore, bool? loadingMore}) => TimelineState(
    items: items ?? this.items,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}

class TimelineController extends AsyncNotifier<TimelineState> {
  TimelineController(this.roomId);

  final String roomId;

  KokshaClient? get _client => ref.read(clientProvider);

  @override
  Future<TimelineState> build() async {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.timeline && u.roomId == roomId, (_) => reload());
    // `reload` reads only the latest page, the deleted message may be above it.
    listenUpdates(ref, (u) => u.kind == UpdateKind.messageDeleted && u.roomId == roomId, (u) {
      _drop({...?u.body?.split('\n')});
    });
    if (c == null) return const TimelineState(hasMore: false);
    final page = await c.timeline(roomId: roomId);
    return TimelineState(items: page.items, hasMore: page.hasMore);
  }

  void _drop(Set<String> ids) {
    if (state.value case final cur? when cur.items.any((i) => ids.contains(i.id))) {
      state = AsyncData(cur.copyWith(items: cur.items.where((i) => !ids.contains(i.id)).toList()));
    }
  }

  /// Delete messages: all of them leave the timeline at once, the ones that
  /// could not be deleted come back.
  ///
  /// [forMe]: only on own devices, others keep them.
  Future<void> delete(List<String> ids, {bool forMe = false}) async {
    _drop(ids.toSet());
    try {
      await (forMe ? _client?.dismissMessages(eventIds: ids) : _client?.deleteMessages(roomId: roomId, eventIds: ids));
    } catch (_) {
      ref.invalidateSelf();
      rethrow;
    }
  }

  /// Read the latest page again, keeping the earlier events already loaded.
  Future<void> reload() async {
    final c = _client;
    if (c == null) return;
    try {
      final page = await c.timeline(roomId: roomId);
      final cur = state.value ?? const TimelineState();
      final firstNew = page.items.where((i) => i.state == SendState.sent).firstOrNull?.seq;
      final older = firstNew == null
          ? const <TimelineItem>[]
          : cur.items.where((i) => i.state == SendState.sent && i.seq < firstNew).toList();
      state = AsyncData(cur.copyWith(items: [...older, ...page.items], hasMore: older.isEmpty ? page.hasMore : null));
    } catch (_) {
      // The next successful load will show the state; the timeline is not
      // cleared.
    }
  }

  /// Load earlier events.
  Future<void> loadMore() async {
    final c = _client;
    final cur = state.value;
    if (c == null || cur == null || !cur.hasMore || cur.loadingMore) return;
    final oldest = cur.items.where((i) => i.state == SendState.sent).firstOrNull?.seq;
    if (oldest == null) return;
    state = AsyncData(cur.copyWith(loadingMore: true));
    try {
      final page = await c.timeline(roomId: roomId, before: oldest);
      final now = state.value ?? cur;
      state = AsyncData(now.copyWith(items: [...page.items, ...now.items], hasMore: page.hasMore, loadingMore: false));
    } catch (_) {
      state = AsyncData((state.value ?? cur).copyWith(loadingMore: false));
    }
  }
}

final timelineProvider = AsyncNotifierProvider.family<TimelineController, TimelineState, String>(
  TimelineController.new,
);

/// Pinned messages of a chat, recently pinned first.
class PinsController extends AsyncNotifier<List<TimelineItem>> {
  PinsController(this.roomId);

  final String roomId;

  @override
  Future<List<TimelineItem>> build() async {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.pins && u.roomId == roomId, (_) => ref.invalidateSelf());
    if (c == null) return const [];
    try {
      return await c.pins(roomId: roomId);
    } catch (_) {
      // An old server does not know pins; without a connection the previous
      // ones stay.
      return state.value ?? const [];
    }
  }
}

final pinsProvider = AsyncNotifierProvider.family<PinsController, List<TimelineItem>, String>(PinsController.new);

/// A chat opened "quietly": the other person will not see that it was read.
/// Works while the chat is open.
class PeekRoom extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(selectedRoomProvider, (_, next) {
      if (next != state) state = null;
    });
    return null;
  }

  void open(String roomId) {
    state = roomId;
    ref.read(selectedRoomProvider.notifier).select(roomId);
  }

  void stop() => state = null;
}

final peekRoomProvider = NotifierProvider<PeekRoom, String?>(PeekRoom.new);

/// A chat that came back by itself with its tab, not by a press on it: its new
/// messages count as read only after a press on the conversation.
class UntouchedRoom extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(selectedRoomProvider, (_, next) {
      if (next != state) state = null;
    });
    return null;
  }

  void open(String roomId) {
    state = roomId;
    ref.read(selectedRoomProvider.notifier).select(roomId);
  }

  void touch() => state = null;
}

final untouchedRoomProvider = NotifierProvider<UntouchedRoom, String?>(UntouchedRoom.new);

/// The room opened last in each tab: "Servers" (`true`) or "Chats".
class LastRooms extends Notifier<Map<bool, String>> {
  @override
  Map<bool, String> build() {
    ref.watch(currentSessionProvider);
    ref.listen(selectedRoomProvider, (_, next) {
      final kind = next == null ? null : _kind(next);
      if (kind != null) state = {...state, kind == RoomKind.channel: next!};
    });
    return const {};
  }

  RoomKind? _kind(String roomId) => ref.read(clientProvider)?.room(roomId: roomId)?.kind;

  /// The tab was switched: back to where the person was in it.
  void comeBack({required bool servers}) {
    final now = ref.read(selectedRoomProvider);
    if (now != null && (_kind(now) == RoomKind.channel) == servers) return;
    final last = state[servers];
    if (last != null && _kind(last) != null) ref.read(untouchedRoomProvider.notifier).open(last);
  }
}

final lastRoomsProvider = NotifierProvider<LastRooms, Map<bool, String>>(LastRooms.new);

/// A request to show a message in the chat timeline (a reply, a pinned one).
class JumpTarget extends Notifier<String?> {
  JumpTarget(this.roomId);

  final String roomId;

  @override
  String? build() => null;

  void go(String eventId) => state = eventId;
  void done() => state = null;
}

final jumpProvider = NotifierProvider.family<JumpTarget, String?, String>(JumpTarget.new);

/// Who is typing in the room.
class TypingController extends Notifier<List<String>> {
  TypingController(this.roomId);

  final String roomId;

  @override
  List<String> build() {
    listenUpdates(ref, (u) => u.kind == UpdateKind.typing && u.roomId == roomId, (u) => state = u.users);
    return const [];
  }
}

final typingProvider = NotifierProvider.family<TypingController, List<String>, String>(TypingController.new);

/// What the message field is doing: replying to a message (maybe quoting part
/// of it) or editing an own one.
class ComposerMode {
  const ComposerMode({this.replyTo, this.quote, this.editing});

  final TimelineItem? replyTo;
  final String? quote;
  final TimelineItem? editing;
}

class ComposerController extends Notifier<ComposerMode> {
  ComposerController(this.roomId);

  final String roomId;

  @override
  ComposerMode build() => const ComposerMode();

  void reply(TimelineItem item, {String? quote}) => state = ComposerMode(replyTo: item, quote: quote);

  void edit(TimelineItem item) => state = ComposerMode(editing: item);

  void clear() => state = const ComposerMode();
}

final composerProvider = NotifierProvider.family<ComposerController, ComposerMode, String>(ComposerController.new);

/// Files dropped into the chat with the mouse: the message field takes them and
/// asks how to send.
class DroppedFiles extends Notifier<List<String>> {
  DroppedFiles(this.roomId);

  final String roomId;

  @override
  List<String> build() => const [];

  void add(List<String> paths) => state = paths;
  void taken() => state = const [];
}

final droppedFilesProvider = NotifierProvider.family<DroppedFiles, List<String>, String>(DroppedFiles.new);

/// Message text selected with the mouse, for "Reply with quote".
typedef TextSelectionInMessage = ({String eventId, String text});

class SelectedText extends Notifier<TextSelectionInMessage?> {
  SelectedText(this.roomId);

  final String roomId;

  @override
  TextSelectionInMessage? build() => null;

  void set(String eventId, String text) => state = text.trim().isEmpty ? null : (eventId: eventId, text: text);
}

final selectedTextProvider = NotifierProvider.family<SelectedText, TextSelectionInMessage?, String>(SelectedText.new);

/// Selected messages (copy, forward, delete several). An empty set means no
/// selection.
class MessageSelection extends Notifier<Set<String>> {
  MessageSelection(this.roomId);

  final String roomId;

  @override
  Set<String> build() => const {};

  void toggle(String id) => state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};

  void set(Set<String> ids) => state = ids;

  void clear() => state = const {};
}

final messageSelectionProvider = NotifierProvider.family<MessageSelection, Set<String>, String>(MessageSelection.new);

/// Own scheduled messages in the room (from the server; read again when the
/// list changes or a message arrives).
class ScheduledController extends AsyncNotifier<List<ScheduledItem>> {
  ScheduledController(this.roomId);

  final String roomId;

  @override
  Future<List<ScheduledItem>> build() async {
    final c = ref.watch(clientProvider);
    listenUpdates(
      ref,
      (u) => (u.kind == UpdateKind.scheduled || u.kind == UpdateKind.timeline) && u.roomId == roomId,
      (_) => ref.invalidateSelf(),
    );
    if (c == null) return const [];
    try {
      return await c.scheduled(roomId: roomId);
    } catch (_) {
      return state.value ?? const [];
    }
  }

  /// Send without waiting for the time.
  Future<void> sendNow(String id) async {
    await ref.read(clientProvider)?.sendScheduledNow(id: id, roomId: roomId);
  }

  Future<void> cancel(String id) async {
    await ref.read(clientProvider)?.cancelScheduled(id: id, roomId: roomId);
  }
}

final scheduledProvider = AsyncNotifierProvider.family<ScheduledController, List<ScheduledItem>, String>(
  ScheduledController.new,
);
