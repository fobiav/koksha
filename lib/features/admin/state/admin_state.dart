// Server administration: settings, users and known servers of the home server.
// The server answers only its administrators.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/messaging/messaging.dart';
import '../../../core/rust/bridge/client/admin.dart';
import '../../reports/state/reports_state.dart';

export '../../../core/rust/bridge/client/admin.dart';

/// How long the server needs to come back after saving its settings.
const serverRestartTime = Duration(seconds: 4);

Future<T?> _ask<T>(Ref ref, Future<T> Function(KokshaClient c) read) async {
  final c = ref.watch(clientProvider);
  return c == null ? null : read(c);
}

final adminSettingsProvider = FutureProvider.autoDispose<List<ServerSettingItem>?>(
  (ref) => _ask(ref, (c) => c.adminSettings()),
);

final adminUsersProvider = FutureProvider.autoDispose<List<ServerUserItem>?>((ref) => _ask(ref, (c) => c.adminUsers()));

final adminServersProvider = FutureProvider.autoDispose<KnownServerList?>((ref) => _ask(ref, (c) => c.adminServers()));

/// The setting with the list of trusted servers.
const _trustedKey = 'KOKSHA_TRUSTED';

/// The setting with the person who gets reports.
const reportsToKey = 'KOKSHA_REPORTS_TO';

/// Trusted servers; `null` while loading and on a server too old to have them.
final trustedServersProvider = Provider.autoDispose<List<String>?>((ref) {
  final s = ref.watch(adminSettingsProvider).value?.where((s) => s.key == _trustedKey).firstOrNull;
  return s?.value.split(',').map((d) => d.trim().toLowerCase()).where((d) => d.isNotEmpty).toList();
});

/// Changes made in the panel. Errors go to the caller, the screen shows them.
class AdminController {
  AdminController(this.ref);

  final Ref ref;

  KokshaClient get _client {
    final c = ref.read(clientProvider);
    if (c == null) throw StateError('no account');
    return c;
  }

  /// `null` returns the value set at installation.
  Future<void> save(Map<String, String?> changes) async {
    await _client.setAdminSettings(
      changes: [for (final MapEntry(:key, :value) in changes.entries) ServerSettingChange(key: key, value: value)],
    );
    await Future<void>.delayed(serverRestartTime);
    ref.invalidate(adminSettingsProvider);
    if (changes.containsKey(_trustedKey)) ref.invalidate(adminServersProvider);
    if (changes.containsKey(reportsToKey)) ref.invalidate(reportsToProvider);
  }

  /// Adds server [domain] to the trusted ones or removes it; [now] is the
  /// current list.
  Future<void> trust(String domain, bool on, List<String> now) => save({
    _trustedKey: [...now.where((d) => d != domain), if (on) domain].join(', '),
  });

  Future<void> setUser(String username, {bool? admin, bool? disabled, bool? canInvite}) async {
    await _client.setAdminUser(username: username, admin: admin, disabled: disabled, canInvite: canInvite);
    ref.invalidate(adminUsersProvider);
  }

  Future<void> addServer(String domain) async {
    await _client.addKnownServer(domain: domain);
    ref.invalidate(adminServersProvider);
  }
}

final adminControllerProvider = Provider<AdminController>(AdminController.new);
