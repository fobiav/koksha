// Sticker packs, favorite and recent stickers, recent emoji.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/prefs.dart';
import '../../../core/storage/file_cache.dart';

/// Own and added packs (from `prefs.enc`, updated by events).
class StickerPacksController extends Notifier<List<StickerPackRef>> {
  @override
  List<StickerPackRef> build() {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.stickers || u.kind == UpdateKind.rooms, (_) => _reload());
    return c == null ? const [] : _read(c);
  }

  List<StickerPackRef> _read(KokshaClient c) {
    try {
      return c.stickerPacks();
    } catch (_) {
      return const [];
    }
  }

  void _reload() {
    final c = ref.read(clientProvider);
    if (c != null) state = _read(c);
  }
}

final stickerPacksProvider = NotifierProvider<StickerPacksController, List<StickerPackRef>>(StickerPacksController.new);

/// A whole pack (the content behind a link never changes, so it is cached).
final stickerPackProvider = FutureProvider.family<StickerPack, StickerPackRef>((ref, pack) async {
  final c = ref.watch(clientProvider);
  if (c == null) throw StateError('no client');
  return c.stickerPack(pack: pack);
});

/// Recent emoji, newest first, the same on all devices.
class RecentEmoji extends Notifier<List<String>> {
  RecentEmoji(this._key);

  final String _key;
  static const _max = 27;

  @override
  List<String> build() {
    try {
      return (jsonDecode(ref.watch(clientPrefProvider(_key)) ?? '[]') as List).cast<String>().toList();
    } on Object {
      return const [];
    }
  }

  void use(String e) {
    final next = [e, ...state.where((x) => x != e)].take(_max).toList();
    ref.read(clientPrefProvider(_key).notifier).set(jsonEncode(next)).ignore();
  }
}

/// Typed into messages.
final recentEmojiProvider = NotifierProvider<RecentEmoji, List<String>>(() => RecentEmoji('recent_emoji'));

/// Set as reactions.
final recentReactionsProvider = NotifierProvider<RecentEmoji, List<String>>(() => RecentEmoji('recent_reactions'));

/// The reaction of one press at the corner of a message.
const favoriteReaction = '❤️';

/// Until there are enough of one's own.
const _usualReactions = ['👍', '😂', '😮', '😢', '🔥'];

/// What is offered at a message at once: the heart always, then the recent ones.
final quickReactionsProvider = Provider<List<String>>(
  (ref) => {favoriteReaction, ...ref.watch(recentReactionsProvider), ..._usualReactions}.take(6).toList(),
);

/// A sticker and its pack: a recent or a favorite one.
typedef PackSticker = ({StickerPackRef pack, Sticker sticker});

const _recentMax = 24;

/// One of the files, or of the pack: its earlier versions held other files, and what is in it is
/// unknown once it is gone from the server.
bool _isOf(PackSticker r, Set<String> sha256s, StickerPackRef? pack) =>
    sha256s.contains(r.sticker.file.sha256) || (pack != null && _samePack(r.pack, pack));

/// The address changes when a pack is edited, the name of an own one stays.
bool _samePack(StickerPackRef a, StickerPackRef b) => a.uri == b.uri || (a.own && b.own && a.name == b.name);

/// Recent stickers, newest first, the same on all devices.
class RecentStickers extends Notifier<List<PackSticker>> {
  static const _key = 'recent_stickers';

  @override
  List<PackSticker> build() => _parse(ref.watch(clientPrefProvider(_key)));

  void use(StickerPackRef pack, Sticker sticker) {
    final next = [
      (pack: pack, sticker: sticker),
      ...state.where((r) => r.sticker.file.sha256 != sticker.file.sha256),
    ].take(_recentMax).toList();
    ref.read(clientPrefProvider(_key).notifier).set(jsonEncode([for (final r in next) _toJson(r)])).ignore();
  }

  /// Take out these stickers and everything of a deleted pack.
  Future<void> removeFiles(Set<String> sha256s, {StickerPackRef? pack}) async {
    final next = state.where((r) => !_isOf(r, sha256s, pack)).toList();
    if (next.length == state.length) return;
    await ref.read(clientPrefProvider(_key).notifier).set(jsonEncode([for (final r in next) _toJson(r)]));
  }

  static List<PackSticker> _parse(String? json) {
    if (json == null) return const [];
    try {
      return [for (final j in jsonDecode(json) as List) _fromJson(j as Map<String, dynamic>)];
    } catch (_) {
      // Written by another version of the app.
      return const [];
    }
  }

  static Map<String, Object?> _toJson(PackSticker r) => {
    'pack': {'uri': r.pack.uri, 'key': r.pack.key, 'sha256': r.pack.sha256, 'name': r.pack.name, 'own': r.pack.own},
    'id': r.sticker.id,
    'emoji': r.sticker.emoji,
    'file': {
      'uri': r.sticker.file.uri,
      'name': r.sticker.file.name,
      'mime': r.sticker.file.mime,
      'size': r.sticker.file.size.toInt(),
      'key': r.sticker.file.key,
      'sha256': r.sticker.file.sha256,
    },
  };

  static PackSticker _fromJson(Map<String, dynamic> j) {
    final p = j['pack'] as Map<String, dynamic>;
    final f = j['file'] as Map<String, dynamic>;
    return (
      pack: StickerPackRef(
        uri: p['uri'] as String,
        key: p['key'] as String,
        sha256: p['sha256'] as String,
        name: p['name'] as String,
        own: p['own'] as bool,
      ),
      sticker: Sticker(
        id: j['id'] as String,
        emoji: j['emoji'] as String?,
        file: Attachment(
          uri: f['uri'] as String,
          name: f['name'] as String,
          mime: f['mime'] as String,
          size: BigInt.from(f['size'] as int),
          key: f['key'] as String,
          sha256: f['sha256'] as String,
        ),
      ),
    );
  }
}

final recentStickersProvider = NotifierProvider<RecentStickers, List<PackSticker>>(RecentStickers.new);

/// Where a sticker goes when it is sent: its pack may have been changed since it
/// was remembered, and then the old link leads nowhere.
StickerPackRef currentPack(List<StickerPackRef> packs, StickerPackRef saved) =>
    packs.where((p) => p.uri == saved.uri).firstOrNull ??
    packs.where((p) => p.own && saved.own && p.name == saved.name).firstOrNull ??
    saved;

/// Favorite stickers from different packs, newest first, the same on all
/// devices.
class FavoriteStickers extends Notifier<List<PackSticker>> {
  static const _key = 'favorite_stickers';

  /// How many fit into the account settings.
  static const max = 120;

  @override
  List<PackSticker> build() => _parse(ref.watch(clientPrefProvider(_key)));

  bool contains(String sha256) => state.any((r) => r.sticker.file.sha256 == sha256);

  /// `false`: there is no more room.
  Future<bool> add(StickerPackRef pack, Sticker sticker) async {
    if (contains(sticker.file.sha256)) return true;
    if (state.length >= max) return false;
    await _set([(pack: pack, sticker: sticker), ...state]);
    return true;
  }

  Future<void> remove(String sha256) => removeFiles({sha256});

  Future<void> removeFiles(Set<String> sha256s, {StickerPackRef? pack}) async {
    final next = state.where((r) => !_isOf(r, sha256s, pack)).toList();
    if (next.length != state.length) await _set(next);
  }

  Future<void> _set(List<PackSticker> next) =>
      ref.read(clientPrefProvider(_key).notifier).set(next.isEmpty ? null : _encode(next));

  /// Packs are written once: the account settings have limited room.
  static String _encode(List<PackSticker> list) {
    final packs = {for (final r in list) r.pack.uri: r.pack}.values.toList();
    return jsonEncode({
      'packs': [
        for (final p in packs) [p.uri, p.key, p.sha256, p.name, p.own],
      ],
      'items': [
        for (final (pack: p, sticker: Sticker(:id, :emoji, :file)) in list)
          [
            packs.indexWhere((x) => x.uri == p.uri),
            id,
            emoji,
            file.uri,
            file.name,
            file.mime,
            file.size.toInt(),
            file.key,
            file.sha256,
          ],
      ],
    });
  }

  static List<PackSticker> _parse(String? json) {
    if (json == null) return const [];
    try {
      final j = jsonDecode(json) as Map<String, dynamic>;
      final packs = [
        for (final p in j['packs'] as List)
          if (p case [final String uri, final String key, final String sha, final String name, final bool own, ...])
            StickerPackRef(uri: uri, key: key, sha256: sha, name: name, own: own),
      ];
      return [
        for (final i in j['items'] as List)
          if (i case [
            final int pack,
            final String id,
            final String? emoji,
            final String uri,
            final String name,
            final String mime,
            final int size,
            final String key,
            final String sha,
            ...,
          ])
            (
              pack: packs[pack],
              sticker: Sticker(
                id: id,
                emoji: emoji,
                file: Attachment(uri: uri, name: name, mime: mime, size: BigInt.from(size), key: key, sha256: sha),
              ),
            ),
      ];
    } catch (_) {
      // Written by another version of the app.
      return const [];
    }
  }
}

final favoriteStickersProvider = NotifierProvider<FavoriteStickers, List<PackSticker>>(FavoriteStickers.new);

/// Delete an own pack so that nothing of it is left: on the server, on this device, among the
/// recent and favorite stickers.
Future<void> deletePackCompletely(WidgetRef ref, StickerPackRef pack) async {
  final client = ref.read(clientProvider);
  if (client == null) return;
  final recent = ref.read(recentStickersProvider.notifier), favorites = ref.read(favoriteStickersProvider.notifier);
  final cached = ref.read(cachedFilesProvider);
  // The pack itself may be gone from the server already.
  final content = await ref.read(stickerPackProvider(pack).future).then<StickerPack?>((p) => p).catchError((_) => null);
  await client.deleteStickerPack(pack: pack);
  final files = {for (final s in content?.stickers ?? const <Sticker>[]) s.file.sha256};
  await recent.removeFiles(files, pack: pack);
  await favorites.removeFiles(files, pack: pack);
  await cached.forget(files);
}

/// How long after startup packs from Telegram are checked.
const telegramCheckDelay = Duration(minutes: 1);

/// How often to see whether it is time to check; the core asks Telegram about a
/// pack once a day.
const telegramCheckEvery = Duration(hours: 1);

/// Keeps own packs imported from Telegram the same as there, while the account
/// is open.
final telegramPacksProvider = Provider<void>((ref) {
  final c = ref.watch(clientProvider);
  if (c == null) return;
  void run() => unawaited(c.updateTelegramPacks().catchError((_) {}));
  final soon = Timer(telegramCheckDelay, run);
  final hourly = Timer.periodic(telegramCheckEvery, (_) => run());
  ref.onDispose(() {
    soon.cancel();
    hourly.cancel();
  });
});

/// A pack on its way from Telegram. [total] is 0 until the server has answered.
typedef StickerImport = ({String link, String? title, int done, int total});

/// How an import ended: [added] is the pack, otherwise [error].
typedef StickerImportEnd = ({StickerPackRef? added, Object? error});

/// Packs being imported from Telegram: this goes on in the background, whatever
/// is open.
class StickerImports extends Notifier<List<StickerImport>> {
  final _ends = StreamController<StickerImportEnd>.broadcast();

  /// Announced by the main window.
  Stream<StickerImportEnd> get ends => _ends.stream;

  @override
  List<StickerImport> build() {
    ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.stickerImport, _progress);
    return const [];
  }

  Future<void> start(String link) async {
    final c = ref.read(clientProvider);
    if (c == null || state.any((i) => i.link == link)) return;
    state = [...state, (link: link, title: null, done: 0, total: 0)];
    StickerImportEnd end;
    try {
      end = (added: await c.importTelegramPack(link: link), error: null);
    } catch (e) {
      end = (added: null, error: e);
    }
    // The account was changed meanwhile.
    if (!ref.mounted || !identical(ref.read(clientProvider), c)) return;
    state = [
      for (final i in state)
        if (i.link != link) i,
    ];
    _ends.add(end);
  }

  void _progress(ClientUpdate u) {
    final parts = (u.body ?? '').split('/').map(int.tryParse).toList();
    if (parts case [final int done, final int total]) {
      state = [
        for (final i in state)
          if (i.link == u.roomId) (link: i.link, title: u.title, done: done, total: total) else i,
      ];
    }
  }
}

final stickerImportsProvider = NotifierProvider<StickerImports, List<StickerImport>>(StickerImports.new);

final stickerImportEndsProvider = StreamProvider<StickerImportEnd>(
  (ref) => ref.watch(stickerImportsProvider.notifier).ends,
);
