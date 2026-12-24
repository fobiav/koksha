import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/ui/person_avatar.dart';

/// Join the call of a room or start it at once without asking (answering a
/// call, a voice channel); another call is left first. Errors as a toast.
Future<void> startCall(BuildContext context, WidgetRef ref, String roomId) async {
  ref.read(selectedRoomProvider.notifier).select(roomId);
  final active = ref.read(activeCallProvider);
  if (active?.roomId == roomId) return;
  final calls = ref.read(activeCallProvider.notifier);
  try {
    if (active != null) await calls.leave();
    await calls.join(roomId);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// The "Call" button: someone is already in the call, join them at once,
/// otherwise ask first to avoid calling by accident. [onStart] runs right
/// before the call (closes the person card).
Future<void> callRoom(BuildContext context, WidgetRef ref, RoomItem room, {VoidCallback? onStart}) async {
  final ongoing = ref.read(knownCallsProvider)[room.roomId];
  if (ongoing == null || ongoing.members.isEmpty) {
    if (await _confirmCall(context, room) != true) return;
  }
  if (!context.mounted) return;
  onStart?.call();
  await startCall(context, ref, room.roomId);
}

Future<bool?> _confirmCall(BuildContext context, RoomItem room) => showAppDialog<bool>(
  context,
  width: 320,
  content: (ctx) {
    final l = L10n.of(ctx);
    return Column(
      children: [
        const AppGap.s(),
        AppPulse(
          child: RoomAvatar(room: room, title: room.title, size: 80, dot: false),
        ),
        const AppGap.l(),
        AppText.title(room.title, maxLines: 1),
        const AppGap.xs(),
        AppText.muted(room.kind == RoomKind.dm ? l.callConfirm : l.callConfirmGroup),
        const AppGap.l(),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 32,
          children: [
            AppRoundButton(
              icon: AppIcons.close,
              tooltip: l.commonCancel,
              tone: AppRoundTone.danger,
              size: 56,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            // Enter calls.
            AppRoundButton(
              icon: AppIcons.call,
              tooltip: l.callConfirmYes,
              tone: AppRoundTone.success,
              size: 56,
              autofocus: true,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ],
    );
  },
);
