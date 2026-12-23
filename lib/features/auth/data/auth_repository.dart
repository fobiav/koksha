// Access to the core for login and sign-up. Screens do not call the bridge
// directly.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/rust/bridge/account/types.dart';
import '../../../core/rust/bridge/api/account.dart' as core;

export '../../../core/rust/bridge/account/types.dart' show InviteLink, RestoreSecretKind, ServerChoice, Session;
export '../../../core/rust/bridge/api/account.dart' show RegistrationMode;

class AuthRepository {
  const AuthRepository();

  /// Default server for sign-up (the first available from the list).
  Future<ServerChoice> pickServer() => core.pickServer();

  /// The server the person typed.
  Future<ServerChoice> resolveServer(String input) => core.resolveServer(input: input);

  /// Server address and code from an invite link; `null` if it is not a link.
  InviteLink? parseInvite(String text) => core.parseInviteLink(text: text);

  /// Server for a name without a domain at login.
  String get defaultServer => core.seedServers().first;

  Future<Session> register({
    required ServerChoice server,
    required String username,
    required String password,
    String? invite,
  }) => core.register(
    input: RegisterInput(
      server: server,
      username: username,
      password: password,
      invite: invite,
      deviceName: core.defaultDeviceName(),
    ),
  );

  Future<Session> login({required String login, required String password}) => core.login(
    input: LoginInput(login: login, password: password, server: defaultServer, deviceName: core.defaultDeviceName()),
  );

  /// "Forgot password?": a new password by the recovery phrase.
  Future<Session> recoverWithPhrase({required String login, required String phrase, required String newPassword}) =>
      core.recoverWithPhrase(
        login: login,
        defaultServer: defaultServer,
        phrase: phrase,
        newPassword: newPassword,
        deviceName: core.defaultDeviceName(),
      );

  /// Restore the account on the backup server when the home one is gone.
  Future<Session> restore({
    required ServerChoice server,
    required String oldAddress,
    required RestoreSecretKind kind,
    required String secret,
    required String username,
    required String password,
  }) => core.restoreAccount(
    server: server,
    oldAddress: oldAddress,
    secret: RestoreSecret(kind: kind, secret: secret),
    newUsername: username,
    newPassword: password,
    deviceName: core.defaultDeviceName(),
  );
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => const AuthRepository());
