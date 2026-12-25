import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/desktop/desktop.dart';
import '../core/notifications/notifications.dart';
import '../core/platform.dart';
import '../features/chats/state/stickers_state.dart';
import '../features/contacts/ui/person_avatar.dart';
import '../l10n/l10n.dart';
import '../ui/kit/kit.dart';
import '../ui/theme/tokens.dart';

/// Top right: work going on in the background and cards of messages from other
/// chats, newest first.
class NoticeStack extends ConsumerWidget {
  const NoticeStack({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final list = ref.watch(noticesProvider);
    final touch = context.tokens.touch;
    final cards = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: context.tokens.space.m,
      children: [
        for (final i in ref.watch(stickerImportsProvider))
          AppProgressCard(
            key: ValueKey('import:${i.link}'),
            icon: AppIcons.sticker,
            title: i.title ?? l.stickerImporting,
            text: i.total == 0 ? l.stickerTelegram : l.stickerImported(i.done, i.total),
            value: i.total == 0 ? null : i.done / i.total,
          ),
        for (final n in list)
          AppNoticeCard(
            key: ValueKey(n.id),
            avatar: PersonAvatar(address: n.address, name: n.title, dot: false, size: touch ? 48 : 40),
            title: n.title,
            text: n.text,
            onTap: () {
              ref.read(openNotifiedProvider)(n.payload);
              ref.read(desktopShellProvider)?.show();
            },
            onClose: () => ref.read(noticesProvider.notifier).remove(n.id),
          ),
      ],
    );
    return touch
        ? ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppNoticeCard.touchWidth),
            child: cards,
          )
        : cards;
  }
}

/// The same cards in the window in the corner of the screen, the newest one at the bottom. Nothing
/// but the cards and their shadows is seen of the window.
class PopupCards extends ConsumerWidget {
  const PopupCards({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final popups = ref.read(popupsProvider.notifier);
    return ColoredBox(
      // Only Windows can show what is behind the window.
      color: context.tokens.colors.background.withValues(alpha: isWindows ? 0 : 1),
      // From the corner up: the window gets its new size a moment earlier or later than the cards
      // change, and they must not be squeezed meanwhile.
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        minHeight: 0,
        maxHeight: double.infinity,
        child: Padding(
          padding: popupEdges,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: popupGap,
            children: [
              for (final n in ref.watch(popupsProvider).reversed)
                SizedBox(
                  key: ValueKey(n.id),
                  height: ref.watch(popupCardHeightProvider),
                  child: AppNoticeCard(
                    life: n.life,
                    avatar: PersonAvatar(address: n.address, name: n.title, dot: false),
                    title: n.title,
                    text: n.text,
                    onTap: () {
                      popups.clearFor(n.payload);
                      ref.read(openNotifiedProvider)(n.payload);
                      ref.read(desktopShellProvider)?.show();
                    },
                    onClose: () => popups.remove(n.id),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
