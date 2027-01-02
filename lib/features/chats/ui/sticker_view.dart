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
import 'emoji_picker.dart';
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
      final file? => AppMoving(child: Image.file(file, fit: BoxFit.contain, gaplessPlayback: true)),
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

  final _search = TextEditingController();
  String _query = '';

  /// What the words of the query mean.
  List<EmojiGroup> _emoji = const [];

  /// As they were on opening: a sent one must not move the list.
  late final _recent = ref.read(recentStickersProvider);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    loadEmoji(Localizations.localeOf(context).languageCode).then((groups) => mounted ? _emoji = groups : null);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final tabs = AppSegmented<_Tab>(
      segments: [AppSegment(_Tab.emoji, l.panelEmoji), AppSegment(_Tab.stickers, l.panelStickers)],
      value: _tab,
      onChanged: (v) => setState(() => _tab = v),
    );
    return SizedBox.expand(
      child: switch (_tab) {
        _Tab.emoji => EmojiPicker(onPicked: widget.onEmoji, lead: tabs),
        _Tab.stickers => _stickers(context, tabs),
      },
    );
  }

  static const _favorites = 'favorites', _recents = 'recent';

  Widget _stickers(BuildContext context, Widget lead) {
    final l = L10n.of(context);
    final packs = ref.watch(stickerPacksProvider);
    final gone = ref.watch(recentStickersProvider).map((r) => r.sticker.file.sha256).toSet();
    final recent = [
      for (final r in _recent)
        if (gone.contains(r.sticker.file.sha256)) r,
    ];
    final favorite = ref.watch(favoriteStickersProvider);
    return AppSectionGrid(
      cell: stickerPanelSize,
      columns: 5,
      lead: lead,
      search: _search,
      searchHint: l.sideSearch,
      onSearch: (v) => setState(() => _query = v.trim()),
      found: _query.isEmpty ? null : _section('', '', null, _found(packs), note: l.sideSearchNothing),
      onAdd: (context, current) => Builder(
        builder: (bctx) => AppIconButton(
          icon: AppIcons.add,
          size: AppIconSize.tool,
          accent: true,
          tooltip: l.stickerAdd,
          onPressed: () {
            final box = bctx.findRenderObject()! as RenderBox;
            showStickerAddMenu(
              context,
              ref,
              box.localToGlobal(Offset.zero),
              pack: packs.where((p) => p.uri == current).firstOrNull,
            );
          },
        ),
      ),
      sections: [
        _section(
          _favorites,
          l.stickerFavorites,
          const AppIcon(AppIcons.favorite),
          favorite,
          note: packs.isEmpty ? l.stickerNoPacks : l.stickerFavoritesEmpty,
        ),
        if (recent.isNotEmpty)
          _section(_recents, l.stickerRecent, const AppIcon(AppIcons.recent), recent, recent: true),
        for (final p in packs) _pack(context, p),
      ],
    );
  }

  /// By the name of the pack, by the emoji of a sticker and by the words of that emoji.
  List<PackSticker> _found(List<StickerPackRef> packs) {
    final words = searchEmoji(_emoji, _query).toSet();
    final byName = <PackSticker>[], byEmoji = <PackSticker>[];
    for (final p in packs) {
      final named = p.name.toLowerCase().contains(_query.toLowerCase());
      for (final s in ref.watch(stickerPackProvider(p)).value?.stickers ?? const <Sticker>[]) {
        if (named) {
          byName.add((pack: p, sticker: s));
        } else if (s.emoji != null && words.contains(s.emoji)) {
          byEmoji.add((pack: p, sticker: s));
        }
      }
    }
    return [...byName, ...byEmoji];
  }

  AppGridSection _pack(BuildContext context, StickerPackRef p) {
    final l = L10n.of(context);
    final pack = ref.watch(stickerPackProvider(p));
    final stickers = pack.value?.stickers ?? const <Sticker>[];
    return _section(
      p.uri,
      p.name,
      switch (stickers) {
        [final first, ...] => StickerImage(file: first.file, size: 32),
        _ => const AppIcon(AppIcons.sticker),
      },
      [for (final s in stickers) (pack: p, sticker: s)],
      note: pack.hasError ? describeError(pack.error!, l) : null,
      onTabMenu: (at) => _packMenu(context, p, at),
      action: Builder(
        builder: (bctx) => AppIconButton(
          icon: AppIcons.more,
          tooltip: l.contactsMore,
          onPressed: () {
            final box = bctx.findRenderObject()! as RenderBox;
            _packMenu(context, p, box.localToGlobal(box.size.bottomLeft(Offset.zero)));
          },
        ),
      ),
    );
  }

  AppGridSection _section(
    String id,
    String title,
    Widget? tab,
    List<PackSticker> items, {
    String? note,
    Widget? action,
    ValueChanged<Offset>? onTabMenu,
    bool recent = false,
  }) => AppGridSection(
    id: id,
    title: title,
    tab: tab ?? const SizedBox.shrink(),
    count: items.length,
    note: note == null ? null : AppText.muted(note, align: TextAlign.center),
    action: action,
    onTabMenu: onTabMenu,
    cell: (context, i) {
      final r = items[i];
      return AppLively(
        key: ValueKey(r.sticker.file.sha256),
        onTap: () => _send(r.pack, r.sticker),
        onMenu: (at) => _stickerMenu(context, r, at, recent: recent),
        child: FittedBox(
          child: StickerImage(file: r.sticker.file, onGone: recent ? () => _forgetRecent(r).ignore() : null),
        ),
      );
    },
  );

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
    actions: info.added
        ? null
        : (ctx) => [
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
