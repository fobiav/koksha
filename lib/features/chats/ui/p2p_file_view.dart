import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/p2p.dart';
import '../../../core/open_file.dart';
import '../../../core/platform.dart';
import '../../../core/storage/downloads.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// A directly transferred file in a message: download, progress, open, sharing.
class P2pFileView extends ConsumerWidget {
  const P2pFileView({super.key, required this.file, required this.item, required this.roomId});

  final P2pFile file;
  final TimelineItem item;
  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final tr = ref.watch(p2pTransferProvider(file.id));
    final client = ref.watch(clientProvider);
    final state = tr?.state ?? P2pState.absent;
    final size = formatSize(file.size.toInt(), l);
    final loading = switch (state) {
      P2pState.searching || P2pState.connecting || P2pState.unreachable || P2pState.downloading => true,
      _ => false,
    };
    final peers = tr?.peers ?? 0;

    final speed = tr?.speed.toInt() ?? 0;
    String moving(String text) => speed > 0 ? '$text · ${l.p2pSpeed(formatSize(speed, l))}' : text;

    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(AppIcons.direct, size: 24),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppBubbleText(file.name),
                    AppBubbleText(
                      switch (state) {
                        P2pState.absent => item.mine ? l.p2pLost(size) : l.p2pFile(size),
                        P2pState.searching => l.p2pSearching(size),
                        P2pState.connecting => l.p2pConnecting(size),
                        P2pState.unreachable => l.p2pUnreachable(size),
                        P2pState.downloading => moving(l.p2pProgress(formatSize(tr!.done.toInt(), l), size, peers)),
                        P2pState.failed => l.p2pFailed(size),
                        P2pState.seeding => peers > 0 ? moving(l.p2pUploading(size, peers)) : l.p2pSeeding(size),
                        P2pState.ready => size,
                      },
                      small: true,
                      muted: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (client != null)
                ...switch (state) {
                  P2pState.absent || P2pState.failed => [
                    AppIconButton(
                      icon: AppIcons.download,
                      tooltip: l.p2pDownload,
                      onPressed: item.state != SendState.sent
                          ? null
                          : () => run(() async {
                              final dir = await ref.read(p2pFolderProvider.future);
                              await client.p2PDownload(roomId: roomId, eventId: item.id, dir: dir);
                            }),
                    ),
                  ],
                  P2pState.searching || P2pState.connecting || P2pState.unreachable || P2pState.downloading => [
                    AppIconButton(
                      icon: AppIcons.close,
                      tooltip: l.p2pCancel,
                      onPressed: () => client.p2PCancel(fileId: file.id),
                    ),
                  ],
                  P2pState.seeding || P2pState.ready => [
                    AppIconButton(
                      icon: AppIcons.openExternal,
                      tooltip: l.fileOpen,
                      onPressed: () => run(() => openFile(tr!.path!, mime: file.mime)),
                    ),
                    if (isDesktop) ...[
                      const AppGap.xs(),
                      AppIconButton(
                        icon: AppIcons.folder,
                        tooltip: l.fileReveal,
                        onPressed: () => revealFile(tr!.path!),
                      ),
                    ],
                    const AppGap.xs(),
                    AppIconButton(
                      icon: state == P2pState.seeding ? AppIcons.seedStop : AppIcons.seed,
                      tooltip: state == P2pState.seeding ? l.p2pSeedStop : l.p2pSeedStart,
                      onPressed: () =>
                          run(() => client.p2PSetSeeding(fileId: file.id, enabled: state != P2pState.seeding)),
                    ),
                  ],
                },
            ],
          ),
          if (loading) ...[
            const SizedBox(height: 8),
            AppProgress(value: state == P2pState.downloading && file.size > BigInt.zero ? tr!.done / file.size : null),
          ],
        ],
      ),
    );
  }
}
