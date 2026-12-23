import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/messaging/messaging.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/theme/tokens.dart';
import '../../chats/state/chats_state.dart';
import '../../chats/ui/chat_view.dart';
import '../../chats/ui/texts.dart';

/// Open a chat in a separate window (or bring the open one forward).
void openChatWindow(BuildContext context, WidgetRef ref, RoomItem room) =>
    ref.read(appWindowsProvider.notifier).open(ChatWindowTarget(room.roomId), roomTitle(room, L10n.of(context)));

/// Content of a separate chat window.
class ChatWindow extends ConsumerWidget {
  const ChatWindow({super.key, required this.target});

  final ChatWindowTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    RoomItem? find(List<RoomItem> rooms) => rooms.where((r) => r.roomId == target.roomId).firstOrNull;
    // The chat was left or deleted: the window has nothing to show; the name
    // changed: the window title changes.
    ref.listen(roomsProvider, (prev, next) {
      final before = find(prev ?? const []);
      final now = find(next);
      if (now == null) {
        if (before != null) ref.read(appWindowsProvider.notifier).close(target);
      } else if (before == null || roomTitle(before, l) != roomTitle(now, l)) {
        ref.read(appWindowsProvider.notifier).setTitle(target, roomTitle(now, l));
      }
    });
    return ColoredBox(
      color: context.tokens.colors.background,
      child: ChatView(roomId: target.roomId, solo: true),
    );
  }
}
