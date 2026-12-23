// Small settings and drafts of the account: [clientPrefProvider] is shared by
// all devices (encrypted, `prefs.enc`), [draftProvider] stays on this one.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'messaging.dart';

/// An account setting by name (a string; its owner decides what is inside).
class ClientPrefNotifier extends Notifier<String?> {
  ClientPrefNotifier(this.key);

  final String key;

  @override
  String? build() {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.rooms, (_) => state = c?.clientPref(key: key));
    return c?.clientPref(key: key);
  }

  Future<void> set(String? value) async {
    state = value;
    await ref.read(clientProvider)?.setClientPref(key: key, value: value);
  }
}

final clientPrefProvider = NotifierProvider.family<ClientPrefNotifier, String?, String>(ClientPrefNotifier.new);

/// An unfinished message of a chat. Written to disk when typing stops.
class DraftNotifier extends Notifier<String> {
  DraftNotifier(this.roomId);

  final String roomId;
  Timer? _save;

  /// Same as `state`, which cannot be read while the provider is closing.
  String _text = '';

  String get _key => 'draft:$roomId';

  @override
  String build() {
    final c = ref.watch(clientProvider);
    ref.onDispose(() {
      if (_save?.isActive ?? false) _store(c, _text);
      _save?.cancel();
    });
    return _text = c?.localValue(key: _key) ?? '';
  }

  void set(String text) {
    if (text == state) return;
    state = _text = text;
    _save?.cancel();
    final c = ref.read(clientProvider);
    // What was sent is erased at once, so it does not come back after closing.
    if (text.isEmpty) return _store(c, text);
    _save = Timer(const Duration(milliseconds: 400), () => _store(c, _text));
  }

  void _store(KokshaClient? c, String text) => c?.setLocalValue(key: _key, value: text);
}

final draftProvider = NotifierProvider.family<DraftNotifier, String, String>(DraftNotifier.new);
