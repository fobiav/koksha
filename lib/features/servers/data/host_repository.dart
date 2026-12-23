// Access to the core for the server on this computer. Screens do not call the
// bridge directly.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/rust/bridge/api/account.dart' show seedServers;
import '../../../core/rust/bridge/api/host.dart' as core;
import '../../../core/rust/bridge/host.dart';

export '../../../core/rust/bridge/host.dart' show HostInfo, HostSettings;

class HostRepository {
  const HostRepository();

  int get defaultPort => core.hostDefaultPort();

  String newInvite() => core.hostNewInvite();

  /// Server data folder: next to the app data.
  Future<String> dataDir() async => '${(await getApplicationSupportDirectory()).path}/host';

  /// Default relay: the first server from the app list.
  String get defaultRelay => 'https://${seedServers().first}';

  /// Domain of a server behind a relay (from the server key, created in the
  /// data folder).
  Future<String> relayDomain(String relay) async => core.hostRelayDomain(dataDir: await dataDir(), relay: relay);

  Future<HostInfo> start(HostSettings s) => core.hostStart(settings: s);

  Future<void> stop() => core.hostStop();

  /// Information about the running server (with its current direct address) or
  /// `null`.
  HostInfo? status() => core.hostStatus();
}

final hostRepositoryProvider = Provider<HostRepository>((ref) => const HostRepository());
