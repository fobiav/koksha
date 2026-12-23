// Own servers installed from this device. The SSH password and key are not
// stored, only the login address, the server key fingerprint and the
// installation result. The invite code is a secret, so the list lies in
// [SecretStore].

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/secrets/secret_store.dart';
import '../data/deploy_repository.dart';

class MyServer {
  const MyServer({
    required this.host,
    required this.port,
    required this.user,
    required this.hostKey,
    required this.url,
    required this.domain,
    required this.registration,
    required this.invite,
    required this.calls,
  });

  /// Login to the VPS.
  final String host;
  final int port;
  final String user;

  /// Confirmed fingerprint of the VPS key (`SHA256:…`).
  final String hostKey;

  /// Result of the last installation or check.
  final String url;
  final String domain;
  final String registration;
  final String invite;
  final bool calls;

  /// One VPS, one entry.
  String get id => '$host:$port';

  factory MyServer.from(SshLogin login, String hostKey, Installed i) => MyServer(
    host: login.host,
    port: login.port,
    user: login.user,
    hostKey: hostKey,
    url: i.url,
    domain: i.domain,
    registration: i.registration,
    invite: i.invite,
    calls: i.calls,
  );

  Map<String, Object> toJson() => {
    'host': host,
    'port': port,
    'user': user,
    'host_key': hostKey,
    'url': url,
    'domain': domain,
    'registration': registration,
    'invite': invite,
    'calls': calls,
  };

  factory MyServer.fromJson(Map<String, dynamic> j) => MyServer(
    host: j['host'] as String,
    port: j['port'] as int,
    user: j['user'] as String,
    hostKey: j['host_key'] as String,
    url: j['url'] as String,
    domain: j['domain'] as String,
    registration: j['registration'] as String,
    invite: j['invite'] as String,
    calls: j['calls'] as bool,
  );

  /// Login without the password: it is asked for before a task.
  SshLogin login({String? password, String? keyPem, String? keyPassphrase}) => SshLogin(
    host: host,
    port: port,
    user: user,
    password: password,
    keyPem: keyPem,
    keyPassphrase: keyPassphrase,
    hostKey: hostKey,
  );
}

class MyServersController extends AsyncNotifier<List<MyServer>> {
  static const storageKey = 'servers.mine.v1';

  SecretStore get _store => ref.read(secretStoreProvider);

  @override
  Future<List<MyServer>> build() async {
    final raw = await _store.read(storageKey);
    if (raw == null) return const [];
    return [for (final j in jsonDecode(raw) as List<dynamic>) MyServer.fromJson(j as Map<String, dynamic>)];
  }

  Future<List<MyServer>> _current() async {
    try {
      return state.value ?? await future;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _save(List<MyServer> list) async {
    await _store.write(storageKey, jsonEncode([for (final s in list) s.toJson()]));
    state = AsyncData(list);
  }

  /// Add a server or update the entry of the same VPS.
  Future<void> put(MyServer server) async {
    final cur = await _current();
    final i = cur.indexWhere((s) => s.id == server.id);
    final next = [...cur];
    if (i < 0) {
      next.add(server);
    } else {
      next[i] = server;
    }
    await _save(next);
  }

  /// Remove from the list (the server on the VPS is not touched).
  Future<void> remove(String id) async {
    final cur = await _current();
    await _save([
      for (final s in cur)
        if (s.id != id) s,
    ]);
  }
}

final myServersProvider = AsyncNotifierProvider<MyServersController, List<MyServer>>(MyServersController.new);
