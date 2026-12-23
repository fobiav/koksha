// State of the login screen: the sign-up server and sending forms.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/accounts/accounts.dart';
import '../data/auth_repository.dart';

/// The server where the account will be created. First chosen automatically (or
/// taken from the offer, see [preferredServerProvider]); the person can type
/// another.
class RegistrationServer extends AsyncNotifier<ServerChoice> {
  /// Typed by the person, and which offer was in force then: a new offer (an
  /// invite link was opened) is more important.
  (String, Object?)? _chosen;

  @override
  Future<ServerChoice> build() {
    final repo = ref.read(authRepositoryProvider);
    final hint = ref.watch(preferredServerProvider);
    if (_chosen case (final input, final at)? when at == hint) return repo.resolveServer(input);
    return hint == null ? repo.pickServer() : repo.resolveServer(hint.url);
  }

  /// The previous search, if still running, no longer decides anything.
  void change(String input) {
    _chosen = (input.trim(), ref.read(preferredServerProvider));
    retry();
  }

  void retry() {
    state = const AsyncLoading();
    ref.invalidateSelf();
  }
}

final registrationServerProvider = AsyncNotifierProvider<RegistrationServer, ServerChoice>(RegistrationServer.new);

/// Sending a form. `null`: nothing was sent.
class AuthController extends Notifier<AsyncValue<void>?> {
  @override
  AsyncValue<void>? build() => null;

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> register({
    required ServerChoice server,
    required String username,
    required String password,
    String? invite,
  }) => _run(
    () => _repo.register(
      server: server,
      username: username.trim(),
      password: password,
      invite: (invite == null || invite.trim().isEmpty) ? null : invite.trim(),
    ),
  );

  Future<void> login({required String login, required String password}) =>
      _run(() => _repo.login(login: login.trim(), password: password));

  Future<void> recoverWithPhrase({required String login, required String phrase, required String newPassword}) =>
      _run(() => _repo.recoverWithPhrase(login: login.trim(), phrase: phrase, newPassword: newPassword));

  /// Restoring on the backup server: first the server at the typed address.
  Future<void> restore({
    required String backupServer,
    required String oldAddress,
    required RestoreSecretKind kind,
    required String secret,
    required String username,
    required String password,
  }) => _run(() async {
    final server = await _repo.resolveServer(backupServer.trim());
    return _repo.restore(
      server: server,
      oldAddress: oldAddress.trim(),
      kind: kind,
      secret: secret,
      username: username.trim(),
      password: password,
    );
  });

  void reset() => state = null;

  Future<void> _run(Future<Session> Function() call) async {
    if (state is AsyncLoading) return;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final session = await call();
      await ref.read(accountsProvider.notifier).add(session);
      ref.read(addingAccountProvider.notifier).set(false);
      ref.read(preferredServerProvider.notifier).set(null);
    });
    if (ref.mounted) state = result;
  }
}

final authControllerProvider = NotifierProvider<AuthController, AsyncValue<void>?>(AuthController.new);
