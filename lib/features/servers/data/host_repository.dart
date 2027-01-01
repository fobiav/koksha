// Access to the core for the servers on this computer. Screens do not call the
// bridge directly.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/rust/bridge/api/account.dart' show seedServers;
import '../../../core/rust/bridge/api/host.dart' as core;
import '../../../core/rust/bridge/host.dart';

export '../../../core/rust/bridge/host.dart' show HostInfo, HostSettings;

class HostRepository {
  const HostRepository();

  /// A random code without characters that need escaping: an invite or a name
  /// of a folder.
  String newCode() => core.hostNewInvite();

  /// Where the data of a server is: [folder] next to the app data.
  Future<String> dataDir(String folder) async => '${(await getApplicationSupportDirectory()).path}/$folder';

  /// Default relay: the first server from the app list.
  String get defaultRelay => 'https://${seedServers().first}';

  /// Domain of a server behind a relay (from the server key, created in the
  /// data folder).
  Future<String> relayDomain(String dataDir, String relay) => core.hostRelayDomain(dataDir: dataDir, relay: relay);

  Future<HostInfo> start(HostSettings s) => core.hostStart(settings: s);

  Future<void> stop(String dataDir) => core.hostStop(dataDir: dataDir);

  /// Stops the server and deletes everything it has.
  Future<void> delete(String dataDir) => core.hostDelete(dataDir: dataDir);

  /// Information about a running server (with its current direct address) or
  /// `null`.
  HostInfo? status(String dataDir) => core.hostStatus(dataDir: dataDir);
}

final hostRepositoryProvider = Provider<HostRepository>((ref) => const HostRepository());
