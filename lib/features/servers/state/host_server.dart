// The servers on this computer: the choices (name, domain, port, code) are kept
// in [SecretStore] (an invite code is a secret); a server starts by a button
// and again by itself with the app unless it was stopped.

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/secrets/secret_store.dart';
import '../data/host_repository.dart';

/// The person's choice. The domain changes only by moving accounts, so it
/// cannot be edited after creation.
class HostChoice {
  const HostChoice({
    required this.folder,
    required this.name,
    required this.domain,
    required this.port,
    required this.invite,
    this.relay,
    this.on = false,
  });

  /// Where its data is, see [HostRepository.dataDir]. Names the server.
  final String folder;
  final String name;
  final String domain;
  final int port;
  final String invite;

  /// Relay address (access from the internet) or `null` for the own network
  /// only.
  final String? relay;

  /// Was running when the app was closed: start again.
  final bool on;

  HostChoice copyWith({int? port, bool? on}) => HostChoice(
    folder: folder,
    name: name,
    domain: domain,
    port: port ?? this.port,
    invite: invite,
    relay: relay,
    on: on ?? this.on,
  );

  Map<String, Object> toJson() => {
    'folder': folder,
    'name': name,
    'domain': domain,
    'port': port,
    'invite': invite,
    'relay': ?relay,
    'on': on,
  };

  factory HostChoice.fromJson(Map<String, dynamic> j) => HostChoice(
    // The only server of the versions that could have one.
    folder: j['folder'] as String? ?? 'host',
    name: j['name'] as String,
    domain: j['domain'] as String,
    port: j['port'] as int,
    invite: j['invite'] as String,
    relay: j['relay'] as String?,
    on: j['on'] as bool? ?? false,
  );
}

class HostServer {
  const HostServer({required this.choice, this.info, this.busy = false, this.error});

  final HostChoice choice;

  /// `null`: not running.
  final HostInfo? info;
  final bool busy;
  final Object? error;

  /// Another program holds the port.
  bool get portTaken => switch (error) {
    CoreError(:final kind) => kind == CoreErrorKind.portTaken,
    _ => false,
  };
}

class HostController extends AsyncNotifier<List<HostServer>> {
  static const storageKey = 'host.v2';

  /// One server without a folder.
  static const _oldKey = 'host.v1';

  HostRepository get _repo => ref.read(hostRepositoryProvider);
  SecretStore get _store => ref.read(secretStoreProvider);

  @override
  Future<List<HostServer>> build() async {
    final choices = await _load();
    return Future.wait([for (final c in choices) c.on ? _run(c) : Future.value(HostServer(choice: c))]);
  }

  Future<List<HostChoice>> _load() async {
    if (await _store.read(storageKey) case final raw?) {
      return [for (final c in jsonDecode(raw) as List) HostChoice.fromJson(c as Map<String, dynamic>)];
    }
    final old = await _store.read(_oldKey);
    if (old == null) return const [];
    final choices = [HostChoice.fromJson(jsonDecode(old) as Map<String, dynamic>)];
    await _save(choices);
    await _store.delete(_oldKey);
    return choices;
  }

  Future<void> _save(Iterable<HostChoice> all) =>
      _store.write(storageKey, jsonEncode([for (final c in all) c.toJson()]));

  /// [port] `null`: a free one.
  Future<HostInfo> _start(HostChoice c, int? port) async => _repo.start(
    HostSettings(
      dataDir: await _repo.dataDir(c.folder),
      name: c.name,
      domain: c.domain,
      port: port,
      invite: c.invite,
      relay: c.relay,
    ),
  );

  Future<HostServer> _run(HostChoice c, {bool anyPort = false}) async {
    try {
      final info = await _start(c, anyPort ? null : c.port);
      return HostServer(
        choice: c.copyWith(port: info.port, on: true),
        info: info,
      );
    } on CoreError catch (e) {
      // People come through the relay and do not see the port.
      if (e.kind == CoreErrorKind.portTaken && c.relay != null && !anyPort) return _run(c, anyPort: true);
      return HostServer(choice: c, error: e);
    }
  }

  HostServer? _find(String folder) => state.value?.where((s) => s.choice.folder == folder).firstOrNull;

  /// Puts the server in its place in the list, `null` removes it.
  Future<void> _put(String folder, HostServer? next) async {
    final all = [
      for (final s in state.value ?? const <HostServer>[])
        if (s.choice.folder != folder) s else ?next,
    ];
    state = AsyncData(all);
    await _save(all.map((s) => s.choice));
  }

  /// Create a server and start it at once. With a relay the domain comes from
  /// the server key (`pc-….<relay domain>`) and [domain] is not needed. An
  /// error (the relay is silent or not a relay, the port is taken) goes to the
  /// caller, and nothing is left of the server.
  Future<void> create({required String name, String domain = '', String? relay, int? port}) async {
    final before = await future;
    final folder = 'hosts/${_repo.newCode()}';
    final dir = await _repo.dataDir(folder);
    try {
      final address = relay == null ? domain.trim().toLowerCase() : await _repo.relayDomain(dir, relay);
      final choice = HostChoice(
        folder: folder,
        name: name.trim().isEmpty ? address : name.trim(),
        domain: address,
        port: port ?? 0,
        invite: _repo.newCode(),
        relay: relay,
        on: true,
      );
      final info = await _start(choice, port);
      final all = [
        ...state.value ?? before,
        HostServer(
          choice: choice.copyWith(port: info.port),
          info: info,
        ),
      ];
      state = AsyncData(all);
      await _save(all.map((s) => s.choice));
    } catch (_) {
      await _repo.delete(dir);
      rethrow;
    }
  }

  Future<void> start(String folder, {bool anyPort = false}) async {
    final s = _find(folder);
    if (s == null || s.busy || s.info != null) return;
    await _put(folder, HostServer(choice: s.choice, busy: true));
    await _put(folder, await _run(s.choice, anyPort: anyPort));
  }

  Future<void> stop(String folder) async {
    final s = _find(folder);
    if (s == null || s.busy) return;
    await _put(folder, HostServer(choice: s.choice, info: s.info, busy: true));
    await _repo.stop(await _repo.dataDir(folder));
    await _put(folder, HostServer(choice: s.choice.copyWith(on: false)));
  }

  /// Deletes the server with all its accounts, messages and files.
  Future<void> remove(String folder) async {
    final s = _find(folder);
    if (s == null || s.busy) return;
    await _put(folder, HostServer(choice: s.choice, info: s.info, busy: true));
    try {
      await _repo.delete(await _repo.dataDir(folder));
      await _put(folder, null);
    } catch (e) {
      await _put(folder, HostServer(choice: s.choice.copyWith(on: false), error: e));
    }
  }

  /// Read the information of a running server again: the direct address appears
  /// and disappears by itself (router, spec 10 §10.3).
  Future<void> refresh(String folder) async {
    final dir = await _repo.dataDir(folder);
    final s = _find(folder);
    if (s?.info == null || s!.busy) return;
    final info = _repo.status(dir);
    if (info == null || info.direct == s.info!.direct) return;
    await _put(folder, HostServer(choice: s.choice, info: info));
  }
}

final hostProvider = AsyncNotifierProvider<HostController, List<HostServer>>(HostController.new);
