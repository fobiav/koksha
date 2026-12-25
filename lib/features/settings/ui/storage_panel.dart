import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/platform.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/storage/downloads.dart';
import '../../../core/storage/file_cache.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/state/chats_state.dart';
import '../../chats/ui/texts.dart';
import '../../spaces/state/spaces_state.dart';

/// Cache size on the device (recounted after clearing).
final cacheSizeProvider = FutureProvider.autoDispose<int>((ref) async {
  final cache = await ref.watch(fileCacheProvider.future);
  return cache.size();
});

/// Own files on the server.
final serverFilesProvider = FutureProvider.autoDispose<ServerFiles?>((ref) async {
  final client = ref.watch(clientProvider);
  return client?.serverFiles();
});

/// The "Storage" block under the cache limit setting: the cache on the device
/// and own files on the server.
class StoragePanel extends ConsumerWidget {
  const StoragePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    // The limit was lowered: the excess is erased at once.
    ref.listen(settingsProvider, (_, _) async {
      final cache = await ref.read(fileCacheProvider.future);
      await cache.trim(ref.read(settingsProvider.notifier).valueOf(cacheLimitSetting) * 1024 * 1024 * 1024);
      ref.invalidate(cacheSizeProvider);
    });
    final cacheSize = ref.watch(cacheSizeProvider);
    final hasClient = ref.watch(clientProvider) != null;
    final files = hasClient ? ref.watch(serverFilesProvider) : null;

    return Column(
      children: [
        AppSettingRow(
          title: l.storageCache,
          description: switch (cacheSize) {
            AsyncData(:final value) => l.storageCacheSize(formatSize(value, l)),
            _ => l.storageCounting,
          },
          control: AppButton(
            label: l.storageCacheClear,
            variant: AppButtonVariant.ghost,
            onPressed: cacheSize.value == null || cacheSize.value == 0 ? null : () => _clearCache(context, ref),
          ),
        ),
        if (isDesktop)
          AppSettingRow(
            title: l.storageDownloads,
            description: l.storageDownloadsHint,
            control: AppButton(
              label: l.storageDownloadsOpen,
              variant: AppButtonVariant.ghost,
              onPressed: () async => openFolder((await downloadsDir()).path),
            ),
          ),
        if (files != null)
          AppSettingRow(
            title: l.storageServer,
            description: switch (files) {
              AsyncData(value: final f?) => _usage(l, f),
              AsyncError() => l.storageServerFailed,
              _ => l.storageCounting,
            },
            control: AppButton(
              label: l.storageServerFiles,
              variant: AppButtonVariant.ghost,
              onPressed: files.value == null ? null : () => showServerFilesDialog(context, ref),
            ),
          ),
        if (files?.value case ServerFiles(:final used, quota: final quota?) when quota > BigInt.zero) ...[
          AppProgress.usage((used / quota).clamp(0, 1).toDouble()),
          if (used / quota >= 0.8) ...[
            const AppGap.s(),
            AppStatus(
              tone: used / quota >= 0.95 ? AppStatusTone.danger : AppStatusTone.warning,
              text: used >= quota ? l.storageFull : l.storageAlmostFull,
            ),
          ],
        ],
      ],
    );
  }

  String _usage(L10n l, ServerFiles f) {
    final used = formatSize(f.used.toInt(), l);
    final quota = f.quota;
    return quota == null ? l.storageServerUsed(used) : l.storageServerUsedOf(used, formatSize(quota.toInt(), l));
  }

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final cache = await ref.read(fileCacheProvider.future);
    await cache.clear();
    ref.invalidate(cacheSizeProvider);
    if (context.mounted) showAppToast(context, L10n.of(context).storageCacheCleared, tone: AppStatusTone.success);
  }
}

/// Order of the own files list.
enum FilesOrder { newest, oldest, largest }

/// Which files to show.
enum FilesFilter {
  all,
  media,
  files;

  bool matches(ServerFile f) {
    final mime = f.mime ?? '';
    final media = mime.startsWith('image/') || mime.startsWith('video/') || mime.startsWith('audio/');
    return switch (this) {
      FilesFilter.all => true,
      FilesFilter.media => media,
      FilesFilter.files => !media,
    };
  }
}

/// How old the files to show are (names are for `storageAge`).
enum FilesAge {
  any(0),
  week(7),
  month(30),
  quarter(90),
  year(365);

  const FilesAge(this.days);
  final int days;
}

/// The place of a file: a room or (without a room) stickers and avatars.
const _elsewhere = '';

String serverFileLabel(L10n l, ServerFile f) => switch (f.kind) {
  ServerFileKind.sticker => l.storageKindSticker(f.name ?? ''),
  ServerFileKind.stickerPack => l.storageKindPack(f.name ?? ''),
  _ => f.name ?? l.storageUnknownFile,
};

/// The window with own files on the server: filter, select and delete.
/// [roomId]: only the files of this chat at first.
Future<void> showServerFilesDialog(BuildContext context, WidgetRef ref, {String? roomId}) async {
  final l = L10n.of(context);
  await showAppDialog<void>(
    context,
    title: l.storageServerFiles,
    width: 560,
    content: (_) => ServerFilesList(roomId: roomId),
    actions: (ctx) => [
      AppButton(label: l.close, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
    ],
  );
}

class ServerFilesList extends ConsumerStatefulWidget {
  const ServerFilesList({super.key, this.roomId});

  final String? roomId;

  @override
  ConsumerState<ServerFilesList> createState() => _ServerFilesListState();
}

class _ServerFilesListState extends ConsumerState<ServerFilesList> {
  final Set<String> _selected = {};
  FilesOrder _order = FilesOrder.newest;
  FilesFilter _filter = FilesFilter.all;
  FilesAge _age = FilesAge.any;

  /// A room, [_elsewhere] or `null` for everywhere.
  late String? _room = widget.roomId;
  bool _busy = false;

  /// Names of chats and channels for the list of places.
  Map<String, String> _titles(L10n l) => {
    for (final r in ref.watch(roomsProvider)) r.roomId: roomTitle(r, l),
    for (final s in ref.watch(spacesProvider))
      for (final c in s.channels) c.roomId: l.mutedChannel(roomTitle(s.space, l), roomTitle(c, l)),
  };

  /// How much is used where, largest first.
  List<(String?, String)> _places(L10n l, List<ServerFile> files) {
    final titles = _titles(l);
    final sizes = <String, int>{};
    for (final f in files) {
      sizes.update(f.roomId ?? _elsewhere, (v) => v + f.size.toInt(), ifAbsent: () => f.size.toInt());
    }
    if (widget.roomId case final id?) sizes.putIfAbsent(id, () => 0);
    final sorted = sizes.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    String name(String id) => id == _elsewhere ? l.storagePlaceOther : titles[id] ?? l.storagePlaceGone;
    return [
      (null, l.storagePlaceAll),
      for (final e in sorted) (e.key, l.storagePlaceSize(name(e.key), formatSize(e.value, l))),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final data = ref.watch(serverFilesProvider);
    final files = data.value?.files;
    if (files == null) {
      return data.hasError ? AppText.muted(l.storageServerFailed) : const Center(child: AppSpinner());
    }
    if (files.isEmpty) return AppText.muted(l.storageServerEmpty);
    final before = DateTime.now().subtract(Duration(days: _age.days)).millisecondsSinceEpoch;
    final shown = [
      for (final f in files)
        if ((_room == null || (f.roomId ?? _elsewhere) == _room) &&
            _filter.matches(f) &&
            (_age == FilesAge.any || f.createdAt.toInt() < before))
          f,
    ];
    switch (_order) {
      case FilesOrder.newest:
        shown.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case FilesOrder.oldest:
        shown.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case FilesOrder.largest:
        shown.sort((a, b) => b.size.compareTo(a.size));
    }
    // Only what is visible is deleted: after a filter change nothing extra
    // stays selected.
    final picked = [
      for (final f in shown)
        if (_selected.contains(f.uri)) f,
    ];
    final pickedSize = picked.fold<int>(0, (s, f) => s + f.size.toInt());

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSelect<String?>(value: _room, options: _places(l, files), onChanged: (v) => setState(() => _room = v)),
        const AppGap.s(),
        AppSegmented<FilesFilter>(
          segments: [
            AppSegment(FilesFilter.all, l.storageFilterAll),
            AppSegment(FilesFilter.media, l.storageFilterMedia),
            AppSegment(FilesFilter.files, l.storageFilterFiles),
          ],
          value: _filter,
          onChanged: (v) => setState(() => _filter = v),
        ),
        const AppGap.s(),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: AppSelect<FilesAge>(
                value: _age,
                options: [for (final a in FilesAge.values) (a, l.storageAge(a.name))],
                onChanged: (v) => setState(() => _age = v),
              ),
            ),
            Expanded(
              child: AppSelect<FilesOrder>(
                value: _order,
                options: [
                  (FilesOrder.newest, l.storageOrderNewest),
                  (FilesOrder.oldest, l.storageOrderOldest),
                  (FilesOrder.largest, l.storageOrderLargest),
                ],
                onChanged: (v) => setState(() => _order = v),
              ),
            ),
          ],
        ),
        const AppGap.s(),
        AppText.caption(l.storageServerHint),
        const AppGap.s(),
        if (shown.isEmpty)
          AppText.muted(l.storageNothing)
        else ...[
          AppCheckbox(
            value: picked.length == shown.length,
            label: l.storageSelectAll(shown.length),
            onChanged: _busy
                ? null
                : (v) => setState(() {
                    _selected.clear();
                    if (v) _selected.addAll(shown.map((f) => f.uri));
                  }),
          ),
          const AppDivider(),
          SizedBox(
            height: 320,
            child: AppRowHang(
              child: ListView.builder(
                itemCount: shown.length,
                itemBuilder: (_, i) {
                  final f = shown[i];
                  return AppCheckbox(
                    value: _selected.contains(f.uri),
                    label: l.storageFileLine(
                      serverFileLabel(l, f),
                      formatSize(f.size.toInt(), l),
                      formatShortDate(f.createdAt.toInt(), l),
                    ),
                    onChanged: _busy ? null : (v) => setState(() => v ? _selected.add(f.uri) : _selected.remove(f.uri)),
                  );
                },
              ),
            ),
          ),
        ],
        const AppGap.m(),
        AppButton(
          label: picked.isEmpty
              ? l.storageDeleteSelected
              : l.storageDeleteSelectedSize(picked.length, formatSize(pickedSize, l)),
          variant: AppButtonVariant.danger,
          busy: _busy,
          onPressed: picked.isEmpty ? null : () => _delete([for (final f in picked) f.uri]),
        ),
      ],
    );
  }

  Future<void> _delete(List<String> uris) async {
    final l = L10n.of(context);
    final ok = await showAppDialog<bool>(
      context,
      title: l.storageDeleteTitle,
      content: (_) => AppText(l.storageDeleteWarning),
      actions: (ctx) => [
        AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
        AppButton(label: l.msgDelete, variant: AppButtonVariant.danger, onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(clientProvider)!.deleteServerFiles(uris: uris);
      _selected.clear();
      ref.invalidate(serverFilesProvider);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
