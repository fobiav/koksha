import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/state/stickers_state.dart';
import '../../chats/ui/sticker_maker.dart';
import '../../chats/ui/sticker_view.dart';

/// The "Stickers" page: own and added packs, a new pack.
class StickersPanel extends ConsumerWidget {
  const StickersPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final packs = ref.watch(stickerPacksProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.muted(l.stickersHint),
        const AppGap.m(),
        AppButtons(
          children: [
            AppButton(
              label: l.stickerMake,
              icon: AppIcons.sticker,
              variant: AppButtonVariant.primary,
              onPressed: () => showStickerMaker(context, ref),
            ),
            AppButton(
              label: l.stickerNewPack,
              icon: AppIcons.add,
              onPressed: () => showStickerPackEditor(context, ref),
            ),
            AppButton(
              label: l.stickerTelegram,
              icon: AppIcons.download,
              onPressed: () => showTelegramImport(context, ref),
            ),
          ],
        ),
        for (final p in packs) ...[const AppGap.l(), _Pack(pack: p)],
        const AppGap.l(),
        AppText.caption(l.emojiCredit),
      ],
    );
  }
}

class _Pack extends ConsumerWidget {
  const _Pack({required this.pack});

  final StickerPackRef pack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final content = ref.watch(stickerPackProvider(pack));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 4,
          children: [
            Expanded(child: AppText.heading(pack.name, maxLines: 1)),
            if (pack.own && content.value?.telegram != null)
              AppIconButton(
                icon: AppIcons.retry,
                tooltip: l.stickerTelegramUpdate,
                onPressed: () => updateFromTelegram(context, ref, pack),
              ),
            if (pack.own)
              AppIconButton(
                icon: AppIcons.edit,
                tooltip: l.stickerEditPack,
                onPressed: () => showStickerPackEditor(context, ref, pack: pack),
              ),
            AppIconButton(
              icon: AppIcons.close,
              tooltip: l.stickerRemovePack,
              onPressed: () async {
                try {
                  await ref.read(clientProvider)?.removeStickerPack(uri: pack.uri);
                } catch (e) {
                  if (context.mounted) showError(context, e);
                }
              },
            ),
            if (pack.own)
              AppIconButton(
                icon: AppIcons.delete,
                tooltip: l.stickerDeletePack,
                onPressed: () => confirmDeletePack(context, ref, pack),
              ),
          ],
        ),
        const AppGap.s(),
        switch (content) {
          AsyncData(:final value) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final s in value.stickers) StickerImage(file: s.file, size: 64)],
          ),
          AsyncError(:final error) => AppText.muted(describeError(error, l)),
          _ => const Align(alignment: Alignment.centerLeft, child: AppSpinner()),
        },
      ],
    );
  }
}
