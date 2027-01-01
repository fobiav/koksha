// What the app and the person in it are doing, for the journal: without it an error there has no
// beginning. Only which part of the app is used: no names, texts or addresses.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/accounts/accounts.dart';
import '../core/app_active.dart';
import '../core/extensions/extensions.dart';
import '../core/log.dart';
import '../core/messaging/messaging.dart';
import '../core/platform.dart';
import '../core/rust/bridge/api/app.dart' show memoryState;
import '../core/settings/settings_store.dart';
import 'navigation.dart';

/// How often the memory is written down.
const _memoryEvery = Duration(minutes: 10);

/// A dragged slider is one change.
const _settled = Duration(seconds: 1);

/// Values that say nothing about the person: a number, a switch, a name of an option.
final _plain = RegExp(r'^-?[a-zA-Z0-9_.]{1,16}$');

final lifeJournalProvider = Provider<void>((ref) {
  ref
    ..listen(appActiveProvider, (_, on) => appLog.add('App', on ? 'in front' : 'not in front'))
    ..listen(navigationProvider, (_, section) => appLog.add('App', 'section ${section.name}'))
    ..listen(selectedRoomProvider, (_, id) {
      final room = id == null ? null : ref.read(clientProvider)?.room(roomId: id);
      appLog.add('App', room == null ? 'no chat is open' : 'a chat is open: ${room.kind.name}');
    })
    ..listen(accountsProvider.select((a) => (a.value?.accounts.length, a.value?.current)), (old, now) {
      if (old == null || old.$1 == null) return appLog.add('Account', 'accounts: ${now.$1 ?? 0}');
      appLog.add('Account', old.$2 == now.$2 ? 'accounts: ${now.$1}' : 'another account, of ${now.$1}');
    })
    ..listen(extensionsProvider.select((s) => s.running.map((i) => i.id).join(', ')), (_, ids) {
      appLog.add('Extensions', ids.isEmpty ? 'none works' : 'work: $ids');
    });

  var before = ref.read(settingsProvider);
  Timer? settling;
  ref.listen(settingsProvider, (_, _) {
    settling?.cancel();
    settling = Timer(_settled, () {
      final now = ref.read(settingsProvider);
      for (final MapEntry(:key, :value) in now.entries) {
        if (before[key] != value) appLog.add('Settings', '$key = ${_plain.hasMatch(value) ? value : '…'}');
      }
      before = now;
    });
  });

  final memory = isWindows ? Timer.periodic(_memoryEvery, (_) => appLog.add('App', memoryState())) : null;
  ref
    ..onDispose(() => settling?.cancel())
    ..onDispose(() => memory?.cancel());
});
