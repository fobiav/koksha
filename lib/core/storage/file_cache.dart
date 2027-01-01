// Cache of decrypted attachments on the device: `KokshaDownloads/Cache/<sha256>`
// on a computer, the private folder of the app on a phone.
// One mechanism for everything: pictures, sound, stickers, "Open" and "Save".

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../messaging/messaging.dart';
import '../platform.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'downloads.dart';

class FileCache {
  FileCache(this.dir, {this.openDir});

  /// Cache folder.
  final String dir;

  /// Temporary copies under their real names for "Open" (cleaned too).
  final String? openDir;

  File file(String sha256) => File('$dir${Platform.pathSeparator}$sha256');

  /// Mark that the file was used (old ones are cleaned by this time).
  void touch(File f) {
    try {
      f.setLastModifiedSync(DateTime.now());
    } on FileSystemException {
      // No rights or the file is gone: it does not matter.
    }
  }

  List<File> _files(String? path) {
    if (path == null) return const [];
    final d = Directory(path);
    if (!d.existsSync()) return const [];
    return d.listSync(recursive: true).whereType<File>().toList();
  }

  /// How many bytes are used (the cache and temporary copies).
  Future<int> size() async {
    var total = 0;
    for (final f in [..._files(dir), ..._files(openDir)]) {
      try {
        total += f.lengthSync();
      } on FileSystemException {
        // The file was deleted while counting.
      }
    }
    return total;
  }

  /// Erase everything.
  Future<void> clear() async {
    for (final path in [dir, openDir]) {
      if (path == null) continue;
      final d = Directory(path);
      if (d.existsSync()) await d.delete(recursive: true);
    }
  }

  /// Delete files not needed for long while the cache is larger than `limit`
  /// bytes (`0` means no limit). Temporary copies go first.
  Future<void> trim(int limit) async {
    if (limit <= 0) return;
    final entries = <(File, int, DateTime)>[];
    for (final f in [..._files(openDir), ..._files(dir)]) {
      try {
        entries.add((f, f.lengthSync(), f.lastModifiedSync()));
      } on FileSystemException {
        continue;
      }
    }
    var total = entries.fold<int>(0, (s, e) => s + e.$2);
    if (total <= limit) return;
    final openPrefix = openDir;
    int rank((File, int, DateTime) e) => openPrefix != null && e.$1.path.startsWith(openPrefix) ? 0 : 1;
    entries.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : a.$3.compareTo(b.$3);
    });
    for (final (f, size, _) in entries) {
      if (total <= limit) break;
      try {
        f.deleteSync();
        total -= size;
      } on FileSystemException {
        continue;
      }
    }
  }
}

final fileCacheProvider = FutureProvider<FileCache>((ref) async {
  String? open;
  try {
    open = '${(await getTemporaryDirectory()).path}${Platform.pathSeparator}koksha-open';
  } catch (_) {
    open = null;
  }
  final dir = isDesktop
      ? (await downloadsDir('Cache')).path
      : '${await ref.watch(dataDirProvider.future)}${Platform.pathSeparator}cache';
  return FileCache(dir, openDir: open);
});

/// Cache limit from settings, bytes (`0` means no limit).
int cacheLimitBytes(Ref ref) => readSetting(ref, cacheLimitSetting) * 1024 * 1024 * 1024;

/// An attachment file in the cache; `download` puts it there if missing. After
/// a download the cache is trimmed to the limit from settings.
final class CachedFiles {
  CachedFiles(this._ref);
  final Ref _ref;

  /// The file if it is in the cache already.
  Future<File?> find(String sha256) async {
    final cache = await _ref.read(fileCacheProvider.future);
    final f = cache.file(sha256);
    if (!f.existsSync()) return null;
    cache.touch(f);
    return f;
  }

  Future<File> get(String sha256, Future<void> Function(String dest) download) async {
    if (await find(sha256) case final f?) return f;
    // The same file may be needed in several places at once.
    return _coming[sha256] ??= () async {
      try {
        final f = (await _ref.read(fileCacheProvider.future)).file(sha256);
        await download(f.path);
        unawaited(_trim());
        return f;
      } finally {
        unawaited(_coming.remove(sha256));
      }
    }();
  }

  final _coming = <String, Future<File>>{};
  bool _trimming = false;
  bool _trimAgain = false;

  /// Counts the whole cache, so it runs apart from the interface and once for many files coming in
  /// a row.
  Future<void> _trim() async {
    _trimAgain = true;
    if (_trimming || !_ref.mounted) return;
    _trimming = true;
    try {
      while (_trimAgain && _ref.mounted) {
        _trimAgain = false;
        final limit = cacheLimitBytes(_ref);
        if (limit <= 0) return;
        final FileCache(:dir, :openDir) = await _ref.read(fileCacheProvider.future);
        await Isolate.run(() => FileCache(dir, openDir: openDir).trim(limit));
      }
    } finally {
      _trimming = false;
    }
  }

  /// Erase the copies of deleted files.
  Future<void> forget(Iterable<String> sha256s) async {
    final cache = await _ref.read(fileCacheProvider.future);
    for (final sha256 in sha256s) {
      try {
        cache.file(sha256).deleteSync();
      } on FileSystemException {
        // It is not in the cache or is open right now: the limit will remove it.
      }
    }
  }
}

final cachedFilesProvider = Provider<CachedFiles>(CachedFiles.new);

/// The decrypted attachment: from the cache, where it lies under the SHA-256 of
/// the ciphertext, or downloaded.
final attachmentFileProvider = Provider<Future<File> Function(Attachment)>(
  (ref) =>
      (a) => ref
          .read(cachedFilesProvider)
          .get(a.sha256, (dest) => ref.read(clientProvider)!.downloadFile(attachment: a, dest: dest)),
);

/// The same file under its own name in a temporary folder: by the extension the
/// system knows how to open and play it.
final namedFileProvider = Provider<Future<File> Function(Attachment)>(
  (ref) => (a) async {
    final src = await ref.read(attachmentFileProvider)(a);
    final open = (await ref.read(fileCacheProvider.future)).openDir ?? (await getTemporaryDirectory()).path;
    final dir = Directory('$open${Platform.pathSeparator}${a.sha256}');
    await dir.create(recursive: true);
    final dest = File('${dir.path}${Platform.pathSeparator}${safeFileName(a.name)}');
    if (!dest.existsSync()) await src.copy(dest.path);
    return dest;
  },
);
