import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/state/chats_state.dart';
import '../../chats/ui/texts.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../spaces/state/spaces_state.dart';

/// Chats, servers and channels with notifications off, in one list.
class MutedPanel extends ConsumerWidget {
  const MutedPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final muted = <(RoomItem, String)>[
      for (final r in ref.watch(roomsProvider))
        if (r.muted) (r, roomTitle(r, l)),
      for (final s in ref.watch(spacesProvider)) ...[
        if (s.space.muted) (s.space, roomTitle(s.space, l)),
        for (final c in s.channels)
          if (c.muted) (c, l.mutedChannel(roomTitle(s.space, l), roomTitle(c, l))),
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.mutedTitle),
        const AppGap.xs(),
        if (muted.isEmpty) AppText.muted(l.mutedEmpty),
        for (final (room, title) in muted)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              spacing: 10,
              children: [
                RoomAvatar(room: room, title: title, size: 32, dot: false),
                Expanded(child: AppText(title, maxLines: 1)),
                AppButton(
                  label: l.mutedEnable,
                  variant: AppButtonVariant.secondary,
                  onPressed: () async {
                    try {
                      await ref.read(clientProvider)?.setMuted(roomId: room.roomId);
                    } catch (e) {
                      if (context.mounted) showError(context, e);
                    }
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}
