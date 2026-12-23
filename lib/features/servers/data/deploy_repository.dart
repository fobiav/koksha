// Access to the core for installing an own server. Screens do not call the
// bridge directly.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/rust/bridge/api/deploy.dart' as core;

export '../../../core/rust/bridge/api/deploy.dart'
    show BackedUp, DeployEvent, DeployEventKind, DeployOutcome, InstallOptions, Installed, Mode, ServerParam, SshLogin;

/// What to do on the VPS (`Action` is taken by Flutter).
typedef DeployAction = core.Action;

class DeployRepository {
  const DeployRepository();

  /// Simple mode settings: the domain is the host itself or `1-2-3-4.sslip.io`
  /// for an IP.
  core.InstallOptions simpleOptions(String host) => core.deploySimpleOptions(host: host);

  /// Server settings for the advanced mode.
  List<core.ServerParam> serverParams() => core.deployServerParams();

  /// Steps of the task in order.
  List<String> steps(core.Action action, {bool ownImage = false}) =>
      core.deploySteps(action: action, ownImage: ownImage);

  /// Fingerprint of the server key before logging in.
  Future<String> hostKey(String host, int port) => core.deployHostKey(host: host, port: port);

  /// Progress of the task; the last event is `done` or `failed`.
  Stream<core.DeployEvent> run(core.SshLogin login, core.Action action, {core.InstallOptions? options}) =>
      core.deployRun(login: login, action: action, options: options);

  /// Download a file from the VPS.
  Future<BigInt> download(core.SshLogin login, String remotePath, String localPath) =>
      core.deployDownload(login: login, remotePath: remotePath, localPath: localPath);

  /// Folder for downloaded backups.
  Future<String> backupDir() async =>
      ((await getDownloadsDirectory()) ?? await getApplicationDocumentsDirectory()).path;
}

final deployRepositoryProvider = Provider<DeployRepository>((ref) => const DeployRepository());
