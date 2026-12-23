// Sticker packs and recent emoji.

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/prefs.dart';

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

/// Recent emoji (in memory, up to 24).
class RecentEmoji extends Notifier<List<String>> {
  @override
  List<String> build() => const [];

  void use(String e) => state = [e, ...state.where((x) => x != e)].take(24).toList();
}

final recentEmojiProvider = NotifierProvider<RecentEmoji, List<String>>(RecentEmoji.new);

/// A recently sent sticker and its pack.
typedef RecentSticker = ({StickerPackRef pack, Sticker sticker});

const _recentMax = 24;

/// Recent stickers, newest first, the same on all devices.
class RecentStickers extends Notifier<List<RecentSticker>> {
  static const _key = 'recent_stickers';

  @override
  List<RecentSticker> build() => _parse(ref.watch(clientPrefProvider(_key)));

  void use(StickerPackRef pack, Sticker sticker) {
    final next = [
      (pack: pack, sticker: sticker),
      ...state.where((r) => r.sticker.file.sha256 != sticker.file.sha256),
    ].take(_recentMax).toList();
    ref.read(clientPrefProvider(_key).notifier).set(jsonEncode([for (final r in next) _toJson(r)])).ignore();
  }

  static List<RecentSticker> _parse(String? json) {
    if (json == null) return const [];
    try {
      return [for (final j in jsonDecode(json) as List) _fromJson(j as Map<String, dynamic>)];
    } catch (_) {
      // Written by another version of the app.
      return const [];
    }
  }

  static Map<String, Object?> _toJson(RecentSticker r) => {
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

  static RecentSticker _fromJson(Map<String, dynamic> j) {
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

final recentStickersProvider = NotifierProvider<RecentStickers, List<RecentSticker>>(RecentStickers.new);
