// Access to the core for the security of the account: devices, recovery phrase,
// backup server, copy of account data, moving. Screens do not call the bridge
// directly.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/rust/bridge/account/types.dart';
import '../../../core/rust/bridge/api/account.dart' as core;

export '../../../core/rust/bridge/account/types.dart' show AccountStatus, DeviceSession, MoveOutcome;

class SecurityRepository {
  const SecurityRepository();

  Future<AccountStatus> status(Session s) => core.accountStatus(session: s);

  /// Where the account is open, this device first.
  Future<List<DeviceSession>> devices(Session s) => core.devices(session: s);

  /// Log out on other devices.
  Future<void> endDevices(Session s, List<String> ids) => core.endDevices(session: s, ids: ids);

  /// A new 12-word phrase (the previous one stops working).
  Future<String> enableRecovery(Session s, String password) => core.enableRecovery(session: s, password: password);

  Future<void> disableRecovery(Session s, String password) => core.disableRecovery(session: s, password: password);

  /// `null`: without a backup server.
  Future<void> setBackupServer(Session s, String? server) => core.setBackupServer(session: s, server: server);

  /// The home server picks a backup one by itself.
  Future<void> autoBackupServer(Session s) => core.autoBackupServer(session: s);

  /// The account continues on the backup server after the home one is gone.
  Future<Session> restoreOnBackup(
    Session old, {
    required String server,
    required String username,
    required String password,
  }) async => core.restoreAccount(
    server: await core.resolveServer(input: server),
    oldAddress: old.address,
    secret: RestoreSecret(kind: RestoreSecretKind.password, secret: password),
    newUsername: username,
    newPassword: password,
    deviceName: core.defaultDeviceName(),
  );

  /// Conversations of the old address stay on this device, read only.
  Future<void> keepHistory(Session old, Session next, String dataDir) =>
      core.keepHistory(old: old, new_: next, dataDir: dataDir);

  /// Refresh the encrypted copy of contacts and rooms.
  Future<void> backupData(Session s) => core.backupAccountData(session: s);

  /// For good; [eraseMessages]: with all messages and files, for everyone.
  Future<void> deleteAccount(Session s, String password, {required bool eraseMessages}) =>
      core.deleteAccount(session: s, password: password, eraseMessages: eraseMessages);

  Future<MoveOutcome> move(
    Session old, {
    required String server,
    required String username,
    required String password,
    String? invite,
  }) async => core.moveAccount(
    old: old,
    server: await core.resolveServer(input: server),
    newUsername: username,
    password: password,
    invite: invite,
    deviceName: core.defaultDeviceName(),
  );
}

final securityRepositoryProvider = Provider<SecurityRepository>((ref) => const SecurityRepository());
