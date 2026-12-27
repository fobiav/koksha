// Which files from chats the person has saved, and where they lie: the message
// shows "Show in folder" instead of "Save".

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_store.dart';

/// Paths by the SHA-256 of the attachment, the newest last. Remembered on the device.
class SavedFiles extends Notifier<Map<String, String>> {
  static const _key = 'files.saved';

  /// Older ones are forgotten.
  static const _most = 500;

  @override
  Map<String, String> build() {
    try {
      final raw = jsonDecode(ref.watch(settingsBackendProvider).load()[_key] ?? '{}');
      return raw is Map ? {for (final e in raw.entries) '${e.key}': '${e.value}'} : const {};
    } on FormatException {
      return const {};
    }
  }

  void remember(String sha256, String path) {
    final all = {...state}..remove(sha256);
    all[sha256] = path;
    _set({for (final e in all.entries.skip(all.length > _most ? all.length - _most : 0)) e.key: e.value});
  }

  /// The saved file if it is still there: the person may have moved or erased it.
  File? find(String sha256) {
    final path = state[sha256];
    if (path == null) return null;
    final file = File(path);
    if (file.existsSync()) return file;
    _set({...state}..remove(sha256));
    return null;
  }

  void _set(Map<String, String> next) {
    state = next;
    unawaited(ref.read(settingsBackendProvider).save(_key, jsonEncode(next)));
  }
}

final savedFilesProvider = NotifierProvider<SavedFiles, Map<String, String>>(SavedFiles.new);

/// Where the attachment is saved, `null` if it is not. Looked up again when it comes into sight.
final savedPathProvider = Provider.autoDispose.family<String?, String>((ref, sha256) {
  final path = ref.watch(savedFilesProvider.select((all) => all[sha256]));
  return path != null && File(path).existsSync() ? path : null;
});
