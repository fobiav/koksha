import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../contacts/ui/person_avatar.dart';
import 'call_actions.dart';

/// Incoming call banner above the window: who is calling, "Accept", "Decline".
class IncomingCallBanner extends ConsumerWidget {
  const IncomingCallBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(incomingCallProvider);
    if (call == null) return const SizedBox.shrink();
    final l = L10n.of(context);
    final t = context.tokens;
    final room = ref.watch(clientProvider)?.room(roomId: call.roomId);
    final caller = call.members.where((m) => m.user == call.startedBy).firstOrNull?.name ?? call.startedBy;
    final group = room != null && room.kind.shared ? room.title : null;
    return Material(
      color: t.colors.surfaceRaised,
      elevation: t.lift,
      borderRadius: BorderRadius.circular(t.radii.l),
      child: Padding(
        padding: EdgeInsets.all(t.space.m),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppFeelSpot(
              id: AppFeelState.callSpot,
              child: PersonAvatar(address: call.startedBy, name: caller, size: 44, dot: false),
            ),
            const AppGap.m(),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.heading(group ?? caller, maxLines: 1),
                AppText.caption(group == null ? l.callIncoming : l.callIncomingGroup(caller)),
              ],
            ),
            const AppGap.xl(),
            AppRoundButton(
              icon: AppIcons.callEnd,
              tooltip: l.callDecline,
              tone: AppRoundTone.danger,
              onPressed: () => ref.read(activeCallProvider.notifier).decline(call),
            ),
            const AppGap.m(),
            AppRoundButton(
              icon: AppIcons.call,
              tooltip: l.callAccept,
              tone: AppRoundTone.success,
              onPressed: () => startCall(context, ref, call.roomId),
            ),
          ],
        ),
      ),
    );
  }
}
