import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/feel/feel.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../core/notifications/notifications.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/chats_state.dart';
import 'texts.dart';

/// Tells the window what happens to the messages of an open chat: they come, go, and get reactions.
/// Called while the chat is being built.
void listenChatFeel(BuildContext context, WidgetRef ref, RoomItem? room, String roomId) {
  if (ref.watch(feelProvider.select((f) => f == null))) return;
  ref.listen(composerProvider(roomId).select((c) => c.replyTo?.id), (_, id) {
    final feel = AppFeel.maybeOf(context);
    if (id != null) feel?.reply(feel.rectOf(id));
  });
  ref.listen(timelineProvider(roomId), (before, after) {
    final feel = AppFeel.maybeOf(context);
    final (old, now) = (before?.value?.items, after.value?.items);
    if (feel == null || old == null || now == null || identical(old, now)) return;
    _compare(context, ref, feel, room, old, now);
  });
}

/// More at once is not an event but a loaded page.
const _most = 3;

void _compare(
  BuildContext context,
  WidgetRef ref,
  AppFeelState feel,
  RoomItem? room,
  List<TimelineItem> old,
  List<TimelineItem> now,
) {
  final before = {for (final i in old) i.id: i};
  final ids = {for (final i in now) i.id};
  final c = context.tokens.colors;
  // The rows are still where they were: the list is rebuilt later.
  final gone = [
    for (final i in old)
      if (!ids.contains(i.id) && i.kind == ItemKind.message && i.state != SendState.sending)
        if (feel.rectOf(i.id) case final at?)
          (at, i.sticker != null || room?.kind == RoomKind.channel ? null : (i.mine ? c.bubbleMine : c.bubbleTheirs)),
  ];
  if (gone.isNotEmpty) feel.deleted(gone);

  final reacted = [
    for (final i in now)
      if (before[i.id] case final was? when i.reactions.isNotEmpty && !identical(was, i))
        for (final r in i.reactions)
          if (r.count > (was.reactions.where((w) => w.key == r.key).firstOrNull?.count ?? 0)) (i.id, r.key),
  ];
  final fresh = now.reversed.takeWhile((i) => !before.containsKey(i.id)).take(_most + 1).toList();
  if (old.isEmpty || fresh.length > _most) fresh.clear();
  if (reacted.isEmpty && fresh.isEmpty) return;
  // They are on the screen after the next frame.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    for (final (id, key) in reacted.take(_most)) {
      if (feel.rectOf(id) case final at?) feel.reacted(key, at);
    }
    for (final i in fresh) {
      final at = feel.rectOf(i.id);
      if (at == null || i.kind != ItemKind.message) continue;
      final emoji = i.sticker?.emoji ?? (isEmojiOnly(messagePlain(i)) ? messagePlain(i).trim().characters.first : null);
      if (i.mine) {
        // A text has flown out from the field.
        if (i.state == SendState.sending && (emoji != null || i.sticker != null)) {
          feel.sentEmoji(emoji ?? '⭐', at, sticker: i.sticker != null);
        }
      } else if (_hearable(ref, room)) {
        if (feel.spec.calls) ref.read(feelSoundsProvider).tune('message');
        feel.arrived(at);
        if (emoji != null && !isClosed(i)) feel.reacted(emoji, at);
      }
    }
  });
}

/// A chat on the screen; the others are told about by notifications.
bool _hearable(WidgetRef ref, RoomItem? room) =>
    room != null &&
    !room.muted &&
    ref.read(roomOnScreenProvider) == room.roomId &&
    ref.read(privacyProvider)?.status != UserStatus.dnd;
