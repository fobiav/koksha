import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/ui/person_avatar.dart';
import '../state/chats_state.dart';
import 'texts.dart';

/// Whether a person can pin: in channels admins, otherwise everyone.
bool canPin(RoomItem? room) => room != null && (room.kind != RoomKind.channel || room.myRole != Role.member);

/// Pin or unpin; an error is shown as a toast.
Future<void> pinMessage(BuildContext context, WidgetRef ref, String roomId, String eventId, bool on) async {
  final l = L10n.of(context);
  try {
    await ref.read(clientProvider)!.pinMessage(roomId: roomId, eventId: eventId, on_: on);
    if (context.mounted) showAppToast(context, on ? l.pinDone : l.pinRemoved);
  } catch (e) {
    if (context.mounted) showError(context, e, api: {ErrorCode.forbidden: l.pinLimit});
  }
}

/// The strip at the top of a chat: a press goes to the pinned message, the next
/// press to the next one.
class PinBar extends ConsumerStatefulWidget {
  const PinBar({super.key, required this.room});

  final RoomItem room;

  @override
  ConsumerState<PinBar> createState() => _PinBarState();
}

class _PinBarState extends ConsumerState<PinBar> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final roomId = widget.room.roomId;
    final pins = ref.watch(pinsProvider(roomId)).value ?? const <TimelineItem>[];
    if (pins.isEmpty) return const SizedBox.shrink();
    final i = _index.clamp(0, pins.length - 1);
    return AppPinBar(
      title: pins.length > 1 ? l.pinTitleOf(i + 1, pins.length) : l.pinTitle,
      text: itemPreview(pins[i], l),
      count: pins.length,
      index: i,
      allTooltip: l.pinsAll,
      onTap: () {
        ref.read(jumpProvider(roomId).notifier).go(pins[i].id);
        setState(() => _index = (i + 1) % pins.length);
      },
      onAll: () => showPinsDialog(context, ref, widget.room),
    );
  }
}

/// All pinned messages of the chat.
Future<void> showPinsDialog(BuildContext context, WidgetRef ref, RoomItem room) {
  final l = L10n.of(context);
  return showAppDialog<void>(
    context,
    title: l.pinsTitle,
    content: (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final pins = ref.watch(pinsProvider(room.roomId)).value ?? const <TimelineItem>[];
        if (pins.isEmpty) return AppText.muted(l.pinsEmpty);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in pins)
              AppListTile(
                leading: PersonAvatar(address: p.sender, name: p.senderName, size: 32, dot: false),
                title: '${p.senderName} · ${formatDay(p.ts, l)}, ${formatTime(p.ts)}',
                subtitle: itemPreview(p, l),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ref.read(jumpProvider(room.roomId).notifier).go(p.id);
                },
                trailing: canPin(room)
                    ? AppIconButton(
                        icon: AppIcons.close,
                        tooltip: l.msgUnpin,
                        onPressed: () => pinMessage(ctx, ref, room.roomId, p.id, false),
                      )
                    : null,
              ),
          ],
        );
      },
    ),
    actions: (ctx) => [AppButton(label: l.close, onPressed: () => Navigator.of(ctx).pop())],
  );
}
