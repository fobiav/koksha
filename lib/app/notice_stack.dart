import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/desktop/desktop.dart';
import '../core/notifications/notifications.dart';
import '../core/platform.dart';
import '../core/settings/settings_registry.dart';
import '../core/settings/settings_store.dart';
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
          _Card(
            key: ValueKey(n.id),
            notice: n,
            avatarSize: touch ? 48 : 40,
            watched: ref.watch(watchedNoticesProvider).app,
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
  const PopupCards({super.key, this.viewers = false});

  /// For those who watch my screen, see [PopupWindowTarget.viewers].
  final bool viewers;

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
                  child: _Card(
                    notice: n,
                    watched:
                        viewers ||
                        (ref.watch(watchedNoticesProvider).screen && !ref.watch(popupsKeptFromShareProvider)),
                    shadow: !viewers,
                    onTap: () {
                      popups.clearFor(n.payload);
                      ref.read(openNotifiedProvider)(n.payload);
                      ref.read(desktopShellProvider)?.show();
                    },
                    onClose: viewers ? null : () => popups.remove(n.id),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({
    super.key,
    required this.notice,
    this.avatarSize = 40,
    required this.watched,
    this.shadow = true,
    required this.onTap,
    required this.onClose,
  });

  final Notice notice;
  final double avatarSize;

  /// Seen by those who watch my stream: everything is hidden and stays so.
  final bool watched;
  final bool shadow;
  final VoidCallback onTap;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = notice;
    final picture = switch (n.picture) {
      final p? => ref.watch(noticePictureProvider(p)).value,
      null => null,
    };
    return AppNoticeCard(
      life: n.life,
      avatar: PersonAvatar(address: n.address, name: n.title, dot: false, size: avatarSize),
      title: n.title,
      text: n.text,
      picture: picture == null
          ? null
          : Image.file(picture, fit: BoxFit.cover, cacheWidth: 168, errorBuilder: (_, _, _) => const SizedBox.shrink()),
      veil: watched
          ? AppNoticeVeil.all
          : switch (watchSetting(ref, notifyHideSetting)) {
              NotifyHide.nothing => AppNoticeVeil.none,
              NotifyHide.text => AppNoticeVeil.text,
              NotifyHide.all => AppNoticeVeil.all,
            },
      reveals: !watched,
      call: n.call,
      shadow: shadow,
      onTap: onTap,
      onClose: onClose,
    );
  }
}
