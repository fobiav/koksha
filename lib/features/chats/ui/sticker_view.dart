// Sticker picture, the emoji and sticker panel above the message field, pack
// windows.

import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/sticker_files.dart';
import '../state/stickers_state.dart';
import 'sticker_maker.dart';

void _sendSticker(WidgetRef ref, String roomId, StickerPackRef saved, Sticker s) {
  final pack = currentPack(ref.read(stickerPacksProvider), saved);
  ref.read(clientProvider)?.sendSticker(roomId: roomId, pack: pack, sticker: s);
  ref.read(recentStickersProvider.notifier).use(pack, s);
}

/// A sticker picture (the file is decrypted to the cache when first shown).
class StickerImage extends ConsumerStatefulWidget {
  const StickerImage({super.key, required this.file, this.size = stickerPanelSize, this.onGone});

  final Attachment file;
  final double size;

  /// The file is no longer on the server: its pack was deleted.
  final VoidCallback? onGone;

  @override
  ConsumerState<StickerImage> createState() => _StickerImageState();
}

class _StickerImageState extends ConsumerState<StickerImage> {
  StreamSubscription<File>? _sub;
  File? _file;
  bool _failed = false;

  /// The size in pixels of the screen for which the file is prepared.
  int _pixels = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(StickerImage old) {
    super.didUpdateWidget(old);
    if (old.file.uri != widget.file.uri) {
      _file = null;
      _load(again: true);
    } else if (old.size != widget.size) {
      _load();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _load({bool again = false}) {
    final pixels = (widget.size * MediaQuery.devicePixelRatioOf(context)).round();
    if (pixels == _pixels && !again) return;
    _pixels = pixels;
    _failed = false;
    _sub?.cancel();
    _sub = ref
        .read(stickerFilesProvider)
        .view(widget.file, pixels)
        .listen(
          (file) => setState(() => _file = file),
          onError: (Object e) {
            setState(() => _failed = true);
            if (e is CoreError && e.apiCode == ErrorCode.notFound) widget.onGone?.call();
          },
        );
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.size,
    child: switch (_file) {
      // An animated Telegram sticker: Lottie in gzip.
      final file? when widget.file.mime == 'application/x-tgsticker' => Lottie.file(
        file,
        decoder: LottieComposition.decodeGZip,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const Center(child: AppIcon(AppIcons.sticker, tone: AppIconTone.muted)),
      ),
      // The first frame stays until the moving picture is decoded.
      final file? => Image.file(file, fit: BoxFit.contain, gaplessPlayback: true),
      null when _failed => const Center(child: AppIcon(AppIcons.sticker, tone: AppIconTone.muted)),
      null => const Center(child: AppSpinner()),
    },
  );
}

enum _Tab { emoji, stickers }

/// The panel above the message field: emoji (inserted into the text) and
/// stickers (sent at once).
class ComposerPanel extends ConsumerStatefulWidget {
  const ComposerPanel({
    super.key,
    required this.roomId,
    required this.onEmoji,
    required this.onSticker,
    this.stickers = false,
  });

  final String roomId;

  /// Open right on stickers.
  final bool stickers;
  final ValueChanged<String> onEmoji;
  final VoidCallback onSticker;

  @override
  ConsumerState<ComposerPanel> createState() => _ComposerPanelState();
}

class _ComposerPanelState extends ConsumerState<ComposerPanel> {
  late _Tab _tab = widget.stickers ? _Tab.stickers : _Tab.emoji;

  /// The open pack (address), [_favorites], or `null` for recent ones or, if
  /// there are none, the first pack.
  String? _pack;

  static const _favorites = 'favorites';

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    return SizedBox.expand(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSegmented<_Tab>(
            segments: [AppSegment(_Tab.emoji, l.panelEmoji), AppSegment(_Tab.stickers, l.panelStickers)],
            value: _tab,
            onChanged: (v) => setState(() => _tab = v),
          ),
          SizedBox(height: t.space.s),
          Expanded(
            child: switch (_tab) {
              _Tab.emoji => AppEmojiPicker(
                searchHint: l.emojiSearch,
                recent: ref.read(recentEmojiProvider),
                recentTitle: l.stickerRecent,
                onPicked: (e) {
                  ref.read(recentEmojiProvider.notifier).use(e);
                  widget.onEmoji(e);
                },
              ),
              _Tab.stickers => _stickers(context),
            },
          ),
        ],
      ),
    );
  }

  Widget _stickers(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final packs = ref.watch(stickerPacksProvider);
    final recent = ref.watch(recentStickersProvider);
    final favorite = ref.watch(favoriteStickersProvider);
    final favorites = _pack == _favorites;
    final current = favorites
        ? null
        : packs.where((p) => p.uri == _pack).firstOrNull ?? (recent.isEmpty ? packs.firstOrNull : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(right: t.space.xs),
                      child: AppChip(
                        label: l.stickerFavorites,
                        selected: favorites,
                        onTap: () => setState(() => _pack = _favorites),
                      ),
                    ),
                    if (recent.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(right: t.space.xs),
                        child: AppChip(
                          label: l.stickerRecent,
                          selected: current == null && !favorites,
                          onTap: () => setState(() => _pack = null),
                        ),
                      ),
                    for (final p in packs)
                      Padding(
                        padding: EdgeInsets.only(right: t.space.xs),
                        child: AppChip(
                          label: p.name,
                          selected: p == current,
                          onTap: () => setState(() => _pack = p.uri),
                          onMenu: (at) => _packMenu(context, p, at),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Builder(
              builder: (bctx) => AppIconButton(
                icon: AppIcons.add,
                tooltip: l.stickerAdd,
                onPressed: () {
                  final box = bctx.findRenderObject()! as RenderBox;
                  showStickerAddMenu(context, ref, box.localToGlobal(Offset.zero), pack: current);
                },
              ),
            ),
          ],
        ),
        SizedBox(height: t.space.s),
        Expanded(
          child: favorites
              ? favorite.isEmpty
                    ? Center(child: AppText.muted(l.stickerFavoritesEmpty, align: TextAlign.center))
                    : _grid(favorite)
              : current == null
              ? recent.isEmpty
                    ? Center(child: AppText.muted(l.stickerNoPacks, align: TextAlign.center))
                    : _grid(recent, recent: true)
              : switch (ref.watch(stickerPackProvider(current))) {
                  AsyncData(:final value) => _grid([for (final s in value.stickers) (pack: current, sticker: s)]),
                  AsyncError(:final error) => Center(child: AppText.muted(describeError(error, l))),
                  _ => const Center(child: AppSpinner()),
                },
        ),
      ],
    );
  }

  Widget _grid(List<PackSticker> items, {bool recent = false}) {
    final t = context.tokens;
    return GridView.extent(
      maxCrossAxisExtent: 84,
      mainAxisSpacing: t.space.xs,
      crossAxisSpacing: t.space.xs,
      children: [
        for (final r in items)
          AppLongPress(
            onMenu: (at) => _stickerMenu(context, r, at, recent: recent),
            child: GestureDetector(
              onSecondaryTapUp: (d) => _stickerMenu(context, r, d.globalPosition, recent: recent),
              child: AppInk(
                borderRadius: BorderRadius.circular(t.radii.m),
                onTap: () => _send(r.pack, r.sticker),
                child: AppTooltip(
                  message: r.sticker.emoji ?? '',
                  byMouse: true,
                  child: StickerImage(
                    key: ValueKey(r.sticker.file.sha256),
                    file: r.sticker.file,
                    onGone: recent ? () => _forgetRecent(r).ignore() : null,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _forgetRecent(PackSticker r) =>
      ref.read(recentStickersProvider.notifier).removeFiles({r.sticker.file.sha256});

  Future<void> _stickerMenu(BuildContext context, PackSticker r, Offset at, {required bool recent}) async {
    final l = L10n.of(context);
    final added = ref.read(favoriteStickersProvider.notifier).contains(r.sticker.file.sha256);
    final action = await showAppMenu<String>(context, at, [
      AppMenuItem('favorite', added ? l.stickerFavoriteRemove : l.stickerFavoriteAdd, icon: AppIcons.favorite),
      if (recent) AppMenuItem('forget', l.stickerRecentRemove, icon: AppIcons.close),
    ]);
    if (!context.mounted) return;
    switch (action) {
      case 'favorite':
        await toggleFavoriteSticker(context, ref, r.pack, r.sticker);
      case 'forget':
        try {
          await _forgetRecent(r);
        } catch (e) {
          if (context.mounted) showError(context, e);
        }
    }
  }

  void _send(StickerPackRef saved, Sticker s) {
    try {
      _sendSticker(ref, widget.roomId, saved, s);
      widget.onSticker();
    } catch (e) {
      showError(context, e);
    }
  }

  Future<void> _packMenu(BuildContext context, StickerPackRef p, Offset at) async {
    final l = L10n.of(context);
    final telegram = p.own && ref.read(stickerPackProvider(p)).value?.telegram != null;
    final action = await showAppMenu<String>(context, at, [
      if (p.own) AppMenuItem('edit', l.stickerEditPack, icon: AppIcons.edit),
      if (telegram) AppMenuItem('telegram', l.stickerTelegramUpdate, icon: AppIcons.retry),
      AppMenuItem('remove', l.stickerRemovePack, icon: AppIcons.close),
      if (p.own) AppMenuItem('delete', l.stickerDeletePack, icon: AppIcons.delete, danger: true),
    ]);
    if (!context.mounted) return;
    try {
      switch (action) {
        case 'edit':
          await showStickerPackEditor(context, ref, pack: p);
        case 'telegram':
          await updateFromTelegram(context, ref, p);
        case 'remove':
          await ref.read(clientProvider)?.removeStickerPack(uri: p.uri);
        case 'delete':
          await confirmDeletePack(context, ref, p);
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

/// Adds a sticker to the favorites or takes it out.
Future<void> toggleFavoriteSticker(BuildContext context, WidgetRef ref, StickerPackRef pack, Sticker sticker) async {
  final l = L10n.of(context);
  final favorites = ref.read(favoriteStickersProvider.notifier);
  try {
    if (favorites.contains(sticker.file.sha256)) {
      await favorites.remove(sticker.file.sha256);
    } else if (!await favorites.add(pack, sticker) && context.mounted) {
      showAppToast(context, l.stickerFavoritesFull(FavoriteStickers.max), tone: AppStatusTone.warning);
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Erases an own pack with its files after a question.
Future<void> confirmDeletePack(BuildContext context, WidgetRef ref, StickerPackRef pack) async {
  final l = L10n.of(context);
  final ok = await showAppDialog<bool>(
    context,
    title: l.stickerDeletePackTitle(pack.name),
    content: (_) => AppText(l.stickerDeletePackText),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(label: l.msgDelete, variant: AppButtonVariant.danger, onPressed: () => Navigator.of(ctx).pop(true)),
    ],
  );
  if (ok != true || !context.mounted) return;
  try {
    await deletePackCompletely(ref, pack);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Brings an imported pack in line with the original in Telegram.
Future<void> updateFromTelegram(BuildContext context, WidgetRef ref, StickerPackRef pack) async {
  final l = L10n.of(context);
  try {
    final changed = await ref.read(clientProvider)?.updateTelegramPack(pack: pack) ?? false;
    if (!context.mounted) return;
    showAppToast(
      context,
      changed ? l.stickerTelegramUpdated : l.stickerTelegramSame,
      tone: changed ? AppStatusTone.success : AppStatusTone.info,
    );
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// "+" at stickers: make a sticker, a new pack, a pack from Telegram.
Future<void> showStickerAddMenu(BuildContext context, WidgetRef ref, Offset at, {StickerPackRef? pack}) async {
  final l = L10n.of(context);
  final action = await showAppMenu<Future<void> Function()>(context, at, [
    AppMenuItem(() => showStickerMaker(context, ref, pack: pack), l.stickerMake, icon: AppIcons.sticker),
    AppMenuItem(() => showStickerPackEditor(context, ref), l.stickerNewPack, icon: AppIcons.add),
    AppMenuItem(() => showTelegramImport(context, ref), l.stickerTelegram, icon: AppIcons.download),
  ]);
  if (context.mounted) await action?.call();
}

/// The window of an own pack: name, stickers (remove), add pictures. Without
/// [pack], a new pack.
Future<void> showStickerPackEditor(BuildContext context, WidgetRef ref, {StickerPackRef? pack}) async {
  final l = L10n.of(context);
  final name = TextEditingController(text: pack?.name ?? '');
  var keep = <Sticker>[];
  if (pack != null) {
    try {
      keep = [...(await ref.read(stickerPackProvider(pack).future)).stickers];
    } catch (e) {
      if (context.mounted) showError(context, e);
      return;
    }
  }
  final add = <String>[];
  var busy = false;
  if (!context.mounted) return;
  await showAppDialog<void>(
    context,
    title: pack == null ? l.stickerNewPack : l.stickerEditPack,
    width: 520,
    content: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final t = ctx.tokens;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: name, label: l.stickerPackName, autofocus: pack == null),
            SizedBox(height: t.space.m),
            Wrap(
              spacing: t.space.s,
              runSpacing: t.space.s,
              children: [
                for (final s in keep)
                  _EditTile(
                    image: StickerImage(file: s.file, size: 64),
                    tooltip: l.stickerRemove,
                    onRemove: () => setState(() => keep.remove(s)),
                  ),
                for (final p in add)
                  _EditTile(
                    image: SizedBox.square(dimension: 64, child: Image.file(File(p), fit: BoxFit.contain)),
                    tooltip: l.stickerRemove,
                    onRemove: () => setState(() => add.remove(p)),
                  ),
              ],
            ),
            SizedBox(height: t.space.s),
            AppText.caption('${l.stickerCount(keep.length + add.length)} · ${l.stickerHint}'),
            SizedBox(height: t.space.s),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: l.stickerPickImages,
                icon: AppIcons.add,
                variant: AppButtonVariant.ghost,
                onPressed: () async {
                  final picked = await FilePicker.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: const ['png', 'webp', 'gif'],
                  );
                  setState(() => add.addAll(picked.map((f) => f.path).whereType<String>()));
                },
              ),
            ),
          ],
        );
      },
    ),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      StatefulBuilder(
        builder: (ctx, setState) => AppButton(
          label: pack == null ? l.stickerCreate : l.stickerSave,
          variant: AppButtonVariant.primary,
          busy: busy,
          onPressed: () async {
            final c = ref.read(clientProvider);
            if (c == null) return;
            setState(() => busy = true);
            try {
              if (pack == null) {
                await c.createStickerPack(name: name.text, paths: add);
              } else {
                await c.editStickerPack(pack: pack, name: name.text, keep: keep, addPaths: add);
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            } catch (e) {
              if (ctx.mounted) showError(ctx, e);
              setState(() => busy = false);
            }
          },
        ),
      ),
    ],
  );
  name.dispose();
}

class _EditTile extends StatelessWidget {
  const _EditTile({required this.image, required this.tooltip, required this.onRemove});

  final Widget image;
  final String tooltip;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      image,
      Positioned(
        right: -8,
        top: -8,
        child: AppIconButton(icon: AppIcons.close, tooltip: tooltip, onPressed: onRemove),
      ),
    ],
  );
}

/// The window of a pack from a received sticker: all stickers and "Add". A
/// press on a sticker sends it to [roomId], even if the pack is not added
/// (`null`: nothing can be sent there).
Future<void> showStickerPackPreview(BuildContext context, WidgetRef ref, StickerInfo info, {String? roomId}) {
  final l = L10n.of(context);
  return showAppDialog<void>(
    context,
    title: info.pack.name,
    width: 520,
    content: (ctx) => Consumer(
      builder: (ctx, ref, _) => switch (ref.watch(stickerPackProvider(info.pack))) {
        AsyncData(:final value) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in value.stickers)
              if (roomId == null)
                StickerImage(file: s.file)
              else
                AppPressable(
                  tooltip: l.stickerSend,
                  onPressed: () {
                    try {
                      _sendSticker(ref, roomId, info.pack, s);
                      Navigator.of(ctx).pop();
                    } catch (e) {
                      showError(ctx, e);
                    }
                  },
                  child: StickerImage(file: s.file),
                ),
          ],
        ),
        AsyncError(:final error) => AppText.muted(describeError(error, l)),
        _ => const Center(child: AppSpinner()),
      },
    ),
    actions: (ctx) => [
      AppButton(label: l.close, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      if (!info.added)
        AppButton(
          label: l.stickerAddPack(info.pack.name),
          variant: AppButtonVariant.primary,
          onPressed: () async {
            try {
              await ref.read(clientProvider)?.addStickerPack(pack: info.pack);
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                showAppToast(ctx, l.stickerAdded(info.pack.name), tone: AppStatusTone.success);
              }
            } catch (e) {
              if (ctx.mounted) showError(ctx, e);
            }
          },
        ),
    ],
  );
}
