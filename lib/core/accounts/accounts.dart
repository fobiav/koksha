// Accounts on this device: the list of sessions, the current account, adding,
// switching and logging out. Sessions (with tokens and keys) are stored only in
// [SecretStore]; other code gets the current session through
// [currentSessionProvider].

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../remembered.dart';
import '../rust/bridge/account/types.dart';
import '../rust/bridge/api/account.dart' as core;
import '../rust/bridge/api/client.dart' show deleteLocalData;
import '../secrets/secret_store.dart';

export '../rust/bridge/account/types.dart' show Session;

/// The list of accounts and the address of the current one.
class AccountsState {
  const AccountsState({this.accounts = const [], this.current});

  final List<Session> accounts;
  final String? current;

  bool get isEmpty => accounts.isEmpty;

  Session? get currentSession {
    for (final s in accounts) {
      if (s.address == current) return s;
    }
    return accounts.isEmpty ? null : accounts.first;
  }
}

/// Logging out on the server. Separate, so tests run without a network.
typedef LogoutFn = Future<void> Function(Session session);

final logoutFnProvider = Provider<LogoutFn>(
  (ref) =>
      (s) => core.logout(session: s),
);

/// Deleting local account data (the chat database) after logging out.
final cleanupFnProvider = Provider<LogoutFn>(
  (ref) => (s) async {
    final dir = await getApplicationSupportDirectory();
    deleteLocalData(dataDir: dir.path, address: s.address);
  },
);

/// Changing the names on the server: the session comes back with what others
/// see.
typedef RenameFn = Future<Session> Function(Session session, Names names);

final renameFnProvider = Provider<RenameFn>(
  (ref) =>
      (s, names) => core.setNames(session: s, names: names),
);

/// Whether the account can be found by name (`prefs.discoverable` on the
/// server).
class DiscoverableFns {
  const DiscoverableFns({required this.read, required this.write});

  final Future<bool> Function(Session session) read;
  final Future<void> Function(Session session, bool on) write;
}

final discoverableFnsProvider = Provider<DiscoverableFns>(
  (ref) => DiscoverableFns(
    read: (s) => core.discoverable(session: s),
    write: (s, on) => core.setDiscoverable(session: s, enabled: on),
  ),
);

/// Own birthday in the profile: read and write (replaced in tests).
class BirthdayFns {
  const BirthdayFns({required this.read, required this.write});

  final Future<String?> Function(Session session) read;
  final Future<void> Function(Session session, String? birthday) write;
}

final birthdayFnsProvider = Provider<BirthdayFns>(
  (ref) => BirthdayFns(
    read: (s) => core.birthday(session: s),
    write: (s, b) => core.setBirthday(session: s, birthday: b),
  ),
);

/// Set (PNG) or remove the own avatar (replaced in tests).
final setAvatarProvider = Provider<Future<void> Function(Session session, Uint8List? image)>(
  (ref) =>
      (s, image) => core.setAvatar(session: s, image: image),
);

/// Own birthday (`MM-DD`) of the current account.
final birthdayProvider = FutureProvider.autoDispose<String?>((ref) async {
  ref.remembered();
  final s = ref.watch(currentSessionProvider);
  if (s == null) return null;
  return ref.read(birthdayFnsProvider).read(s);
});

/// The value for the current account; read again when the account changes.
final discoverableProvider = FutureProvider.autoDispose<bool>((ref) async {
  ref.remembered();
  final s = ref.watch(currentSessionProvider);
  if (s == null) return false;
  return ref.read(discoverableFnsProvider).read(s);
});

class AccountsController extends AsyncNotifier<AccountsState> {
  static const storageKey = 'accounts.v1';

  SecretStore get _store => ref.read(secretStoreProvider);

  @override
  Future<AccountsState> build() async {
    final raw = await _store.read(storageKey);
    if (raw == null) return const AccountsState();
    return decodeAccounts(raw);
  }

  Future<AccountsState> _current() async {
    try {
      return state.value ?? await future;
    } catch (_) {
      // The storage could not be read: start with an empty list.
      return const AccountsState();
    }
  }

  Future<void> _save(AccountsState next) async {
    await _store.write(storageKey, encodeAccounts(next));
    state = AsyncData(next);
  }

  /// Add an account (or refresh the session of the same address) and make it
  /// current.
  Future<void> add(Session session) async {
    final cur = await _current();
    final list = [
      for (final s in cur.accounts)
        if (s.address != session.address) s,
      session,
    ];
    await _save(AccountsState(accounts: list, current: session.address));
  }

  /// Change the names of the current account. Passes a server error to the
  /// caller.
  Future<void> rename(Names names) async {
    final cur = await _current();
    final session = cur.currentSession;
    if (session == null) return;
    await refresh(await ref.read(renameFnProvider)(session, names));
  }

  /// Keep the changed session of an account that is already in the list.
  Future<void> refresh(Session updated) async {
    final now = await _current();
    final list = [for (final s in now.accounts) s.address == updated.address ? updated : s];
    await _save(AccountsState(accounts: list, current: now.current));
  }

  /// The account has moved: the new session takes the place of the old one and
  /// becomes current, the data of the old address is removed from the device.
  Future<void> replace(String oldAddress, Session next) async {
    final cur = await _current();
    final old = cur.accounts.where((s) => s.address == oldAddress).firstOrNull;
    final list = [
      for (final s in cur.accounts)
        if (s.address == oldAddress) next else if (s.address != next.address) s,
      if (old == null) next,
    ];
    await _save(AccountsState(accounts: list, current: next.address));
    if (old == null) return;
    try {
      await ref.read(cleanupFnProvider)(old);
    } catch (_) {
      // The database file is still busy, it can be deleted later.
    }
  }

  Future<void> switchTo(String address) async {
    final cur = await _current();
    if (!cur.accounts.any((s) => s.address == address)) return;
    await _save(AccountsState(accounts: cur.accounts, current: address));
  }

  /// Log out: the device is removed from the server, the session from the
  /// device. If the server is unavailable, the account is still removed
  /// locally.
  Future<void> logout(String address) async {
    final cur = await _current();
    final session = cur.accounts.where((s) => s.address == address).firstOrNull;
    if (session == null) return;
    try {
      await ref.read(logoutFnProvider)(session);
    } catch (_) {
      // The server is unavailable: the token becomes invalid when it expires.
    }
    final list = [
      for (final s in cur.accounts)
        if (s.address != address) s,
    ];
    final current = cur.current == address ? list.firstOrNull?.address : cur.current;
    await _save(AccountsState(accounts: list, current: current));
    try {
      await ref.read(cleanupFnProvider)(session);
    } catch (_) {
      // The database file is still busy, it will be deleted at the next logout
      // of this account.
    }
  }
}

final accountsProvider = AsyncNotifierProvider<AccountsController, AccountsState>(AccountsController.new);

/// The current session or `null` if there are no accounts.
final currentSessionProvider = Provider<Session?>((ref) => ref.watch(accountsProvider).value?.currentSession);

/// One more account is being added (the login screen is shown).
class AddingAccount extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final addingAccountProvider = NotifierProvider<AddingAccount, bool>(AddingAccount.new);

/// The server the sign-up screen offers instead of an automatic choice (for
/// example, the user's own just installed one), and its invite code.
typedef ServerHint = ({String url, String? invite});

class PreferredServer extends Notifier<ServerHint?> {
  @override
  ServerHint? build() => null;

  void set(ServerHint? hint) => state = hint;

  /// Open the sign-up screen on this server.
  void registerOn(ServerHint hint) {
    state = hint;
    ref.read(addingAccountProvider.notifier).set(true);
  }
}

final preferredServerProvider = NotifierProvider<PreferredServer, ServerHint?>(PreferredServer.new);

// --- storage --------------------------------------------------------------

String encodeAccounts(AccountsState s) => jsonEncode({
  'current': s.current,
  'accounts': [for (final a in s.accounts) _sessionToJson(a)],
});

AccountsState decodeAccounts(String raw) {
  final j = jsonDecode(raw) as Map<String, dynamic>;
  final list = [for (final a in j['accounts'] as List<dynamic>) _sessionFromJson(a as Map<String, dynamic>)];
  return AccountsState(accounts: list, current: j['current'] as String?);
}

Map<String, String> _sessionToJson(Session s) => {
  'address': s.address,
  'display_name': s.displayName,
  'api_url': s.apiUrl,
  'token': s.token,
  'device_id': s.deviceId,
  'identity_key': s.identityKey,
  'device_key': s.deviceKey,
  'backup_key': s.backupKey,
};

Session _sessionFromJson(Map<String, dynamic> j) => Session(
  address: j['address'] as String,
  displayName: j['display_name'] as String,
  apiUrl: j['api_url'] as String,
  token: j['token'] as String,
  deviceId: j['device_id'] as String,
  identityKey: j['identity_key'] as String,
  deviceKey: j['device_key'] as String,
  backupKey: j['backup_key'] as String,
);
