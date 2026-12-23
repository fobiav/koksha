// The server on this computer: the choice (name, domain, port, code) is kept in
// [SecretStore] (the invite code is a secret); the server starts by a button
// and again by itself with the app unless it was stopped.

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/secrets/secret_store.dart';
import '../data/host_repository.dart';

/// The person's choice. The domain changes only by moving accounts, so it
/// cannot be edited after creation.
class HostChoice {
  const HostChoice({
    required this.name,
    required this.domain,
    required this.port,
    required this.invite,
    this.relay,
    this.on = false,
  });

  final String name;
  final String domain;
  final int port;
  final String invite;

  /// Relay address (access from the internet) or `null` for the own network
  /// only.
  final String? relay;

  /// Was running when the app was closed: start again.
  final bool on;

  HostChoice copyWith({String? invite, bool? on}) => HostChoice(
    name: name,
    domain: domain,
    port: port,
    invite: invite ?? this.invite,
    relay: relay,
    on: on ?? this.on,
  );

  Map<String, Object> toJson() => {
    'name': name,
    'domain': domain,
    'port': port,
    'invite': invite,
    'relay': ?relay,
    'on': on,
  };

  factory HostChoice.fromJson(Map<String, dynamic> j) => HostChoice(
    name: j['name'] as String,
    domain: j['domain'] as String,
    port: j['port'] as int,
    invite: j['invite'] as String,
    relay: j['relay'] as String?,
    on: j['on'] as bool? ?? false,
  );
}

class HostState {
  const HostState({this.choice, this.info, this.busy = false, this.error});

  /// `null`: the server has not been created yet.
  final HostChoice? choice;

  /// `null`: not running.
  final HostInfo? info;
  final bool busy;
  final Object? error;
}

class HostController extends AsyncNotifier<HostState> {
  static const storageKey = 'host.v1';

  HostRepository get _repo => ref.read(hostRepositoryProvider);
  SecretStore get _store => ref.read(secretStoreProvider);

  @override
  Future<HostState> build() async {
    final raw = await _store.read(storageKey);
    if (raw == null) return const HostState();
    final choice = HostChoice.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    if (!choice.on) return HostState(choice: choice);
    try {
      return HostState(choice: choice, info: await _repo.start(await _settings(choice)));
    } catch (e) {
      return HostState(choice: choice, error: e);
    }
  }

  Future<HostSettings> _settings(HostChoice c) async => HostSettings(
    dataDir: await _repo.dataDir(),
    name: c.name,
    domain: c.domain,
    port: c.port,
    invite: c.invite,
    relay: c.relay,
  );

  Future<void> _save(HostChoice c) => _store.write(storageKey, jsonEncode(c.toJson()));

  /// Create a server and start it at once. With a relay the domain comes from
  /// the server key (`pc-….<relay domain>`) and [domain] is not needed. An
  /// error (the relay is silent or not a relay) goes to the caller.
  Future<void> create({required String name, String domain = '', String? relay, int? port}) async {
    final relayUrl = relay?.trim();
    final finalDomain = (relayUrl != null && relayUrl.isNotEmpty)
        ? await _repo.relayDomain(relayUrl)
        : domain.trim().toLowerCase();
    final choice = HostChoice(
      name: name.trim().isEmpty ? finalDomain : name.trim(),
      domain: finalDomain,
      port: port ?? _repo.defaultPort,
      invite: _repo.newInvite(),
      relay: (relayUrl != null && relayUrl.isNotEmpty) ? relayUrl : null,
    );
    await _save(choice);
    state = AsyncData(HostState(choice: choice));
    await start();
  }

  Future<void> start() async {
    final cur = state.value;
    final choice = cur?.choice;
    if (choice == null || (cur?.busy ?? false)) return;
    state = AsyncData(HostState(choice: choice, busy: true));
    try {
      final info = await _repo.start(await _settings(choice));
      final on = choice.copyWith(on: true);
      await _save(on);
      state = AsyncData(HostState(choice: on, info: info));
    } catch (e) {
      state = AsyncData(HostState(choice: choice, error: e));
    }
  }

  /// Read the information of the running server again: the direct address
  /// appears and disappears by itself (router, spec 10 §10.3).
  void refresh() {
    final cur = state.value;
    final choice = cur?.choice;
    if (choice == null || cur?.info == null || cur!.busy) return;
    final info = _repo.status();
    if (info == null || info.direct == cur.info!.direct) return;
    state = AsyncData(HostState(choice: choice, info: info));
  }

  Future<void> stop() async {
    final choice = state.value?.choice;
    if (choice == null) return;
    state = AsyncData(HostState(choice: choice, info: state.value?.info, busy: true));
    await _repo.stop();
    final off = choice.copyWith(on: false);
    await _save(off);
    state = AsyncData(HostState(choice: off));
  }
}

final hostProvider = AsyncNotifierProvider<HostController, HostState>(HostController.new);
