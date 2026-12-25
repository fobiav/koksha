// Stickers prepared for showing: downloaded, decoded and scaled by the core, kept in the cache.

import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/messaging/messaging.dart';
import '../../../core/rust/bridge/api/video.dart' as bridge;
import '../../../core/storage/file_cache.dart';
import 'stickers_state.dart';

/// Side of a sticker in the panel above the message field.
const stickerPanelSize = 72.0;

const _webm = 'video/webm';

/// How a sticker file is made: from [path], at most [size] pixels, into [to]; [still] is only its
/// first frame. `false`: it cannot be read.
typedef StickerRender = Future<bool> Function({
  required String path,
  required int size,
  required String to,
  required bool still,
});

/// The core does it (replaced in tests).
final stickerRenderProvider = Provider<StickerRender>((ref) => bridge.stickerView);

final class StickerFiles {
  StickerFiles(this._ref);

  final Ref _ref;

  /// Decoding takes a whole core; the interface and the sound of a call need some too.
  final _queue = _Queue((Platform.numberOfProcessors - 2).clamp(1, 6));

  /// What to show at [pixels]: the system shrinks a large picture with a blur, and video stickers
  /// have to be decoded. A video sticker comes twice: its first frame at once, then the moving
  /// one. After the last listener has gone nothing more is prepared.
  Stream<File> view(Attachment a, int pixels) {
    late final StreamController<File> out;
    return (out = StreamController<File>(onListen: () => unawaited(_prepare(out, a, pixels)))).stream;
  }

  Future<void> _prepare(StreamController<File> out, Attachment a, int pixels) async {
    final files = _ref.read(cachedFilesProvider);
    final name = '${a.sha256}.$pixels';
    final video = a.mime == _webm;
    final watchers = _watchers.putIfAbsent(name, () => {})..add(out);
    File? original;
    try {
      if (await files.find(name) case final ready?) return out.add(ready);
      final client = _ref.read(clientProvider);
      if (client == null) return;
      original = await files.get(a.sha256, (dest) => client.downloadFile(attachment: a, dest: dest));
      if (!video && a.mime != 'image/webp') return out.add(original);
      Future<File> render({required bool still}) => files.get(still ? '$name.still' : name, (dest) async {
        final part = '$dest.${_parts++}.part';
        final ok = await _queue.run(
          () => _ref.read(stickerRenderProvider)(path: original!.path, size: pixels, to: part, still: still),
          first: still,
          wanted: () => watchers.any((w) => w.hasListener),
        );
        if (!ok) throw const FormatException('sticker');
        await File(part).rename(dest);
      });
      if (video) out.add(await render(still: true));
      out.add(await render(still: false));
    } on _Unwanted {
      // It is prepared when someone looks at it again.
    } catch (e) {
      original != null && !video ? out.add(original) : out.addError(e);
    } finally {
      watchers.remove(out);
      if (watchers.isEmpty) _watchers.remove(name);
      unawaited(out.close());
    }
  }

  /// Who waits for a picture: one job serves all of them.
  final _watchers = <String, Set<StreamController<File>>>{};
  int _parts = 0;
}

final stickerFilesProvider = Provider<StickerFiles>(StickerFiles.new);

/// How long after startup the stickers used most are prepared.
const stickerWarmupDelay = Duration(seconds: 15);

/// Prepares recent and favorite stickers beforehand, one by one, so the panel opens with them.
final stickerWarmupProvider = Provider<void>((ref) {
  if (ref.watch(clientProvider) == null) return;
  var on = true;
  Future<void> run() async {
    final pixels = (stickerPanelSize * (PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1)).round();
    final list = [...ref.read(recentStickersProvider), ...ref.read(favoriteStickersProvider)];
    for (final s in list) {
      if (!on) return;
      await ref.read(stickerFilesProvider).view(s.sticker.file, pixels).drain<void>().catchError((Object _) {});
    }
  }

  final soon = Timer(stickerWarmupDelay, () => unawaited(run()));
  ref.onDispose(() {
    on = false;
    soon.cancel();
  });
});

/// Nobody waits for the result any more.
class _Unwanted implements Exception {
  const _Unwanted();
}

/// A few jobs at a time; first frames go before everything else.
class _Queue {
  _Queue(this._free);

  int _free;
  final _first = Queue<Completer<void>>();
  final _rest = Queue<Completer<void>>();

  Future<T> run<T>(Future<T> Function() job, {required bool first, required bool Function() wanted}) async {
    if (_free > 0) {
      _free--;
    } else {
      final turn = Completer<void>();
      (first ? _first : _rest).add(turn);
      await turn.future;
    }
    try {
      if (!wanted()) throw const _Unwanted();
      return await job();
    } finally {
      final next = _first.isNotEmpty ? _first : _rest;
      next.isEmpty ? _free++ : next.removeFirst().complete();
    }
  }
}
