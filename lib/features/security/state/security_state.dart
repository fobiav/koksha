// State of the "Security" section and background refresh of the account data
// copy.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/log.dart';
import '../../../core/messaging/messaging.dart';
import '../data/security_repository.dart';

/// Phrase and backup server of the current account.
final accountStatusProvider = FutureProvider.autoDispose<AccountStatus?>((ref) {
  final s = ref.watch(currentSessionProvider);
  return s == null ? null : ref.read(securityRepositoryProvider).status(s);
});

/// Actions of the section. Core errors go to the caller (the screen shows
/// them).
class SecurityController {
  SecurityController(this.ref);

  final Ref ref;

  SecurityRepository get _repo => ref.read(securityRepositoryProvider);

  Session get _session {
    final s = ref.read(currentSessionProvider);
    if (s == null) throw StateError('no account');
    return s;
  }

  Future<String> enableRecovery(String password) async {
    final phrase = await _repo.enableRecovery(_session, password);
    ref.invalidate(accountStatusProvider);
    return phrase;
  }

  Future<void> disableRecovery(String password) async {
    await _repo.disableRecovery(_session, password);
    ref.invalidate(accountStatusProvider);
  }

  Future<void> setBackupServer(String? server) async {
    final s = _session;
    // First a fresh copy of the data: it goes to the backup server together
    // with the key.
    if (server != null) await _repo.backupData(s);
    await _repo.setBackupServer(s, server);
    ref.invalidate(accountStatusProvider);
  }

  /// Moving: the new account becomes current, the old one is removed from the
  /// device.
  Future<MoveOutcome> move({
    required String server,
    required String username,
    required String password,
    String? invite,
  }) async {
    final old = _session;
    final out = await _repo.move(old, server: server, username: username, password: password, invite: invite);
    await _replace(old, out.session);
    return out;
  }

  /// The home server is gone: the account continues on the backup one.
  Future<Session> moveToBackup({required String server, required String username, required String password}) async {
    final old = _session;
    final next = await _repo.restoreOnBackup(old, server: server, username: username, password: password);
    await _replace(old, next);
    return next;
  }

  /// The old address leaves the device, its conversations stay.
  Future<void> _replace(Session old, Session next) async {
    try {
      await _repo.keepHistory(old, next, await ref.read(dataDirProvider.future));
    } catch (e) {
      // The account itself has already moved.
      appLog.add('Move', 'history was not kept: $e');
    }
    await ref.read(accountsProvider.notifier).replace(old.address, next);
  }

  Future<void> autoBackupServer() async {
    final s = _session;
    await _repo.backupData(s);
    await _repo.autoBackupServer(s);
    ref.invalidate(accountStatusProvider);
  }
}

final securityControllerProvider = Provider<SecurityController>(SecurityController.new);

/// How long after startup and after contact changes the copy is refreshed.
const backupDelay = Duration(minutes: 1);

/// How often the copy is refreshed even if nothing changed (rooms, groups).
const backupEvery = Duration(hours: 1);

/// Keeps the copy of account data (contacts, blocks, rooms) fresh: a minute
/// after startup and after contact changes, and once an hour. The only place
/// that refreshes the copy in the background.
final accountBackupProvider = Provider<void>((ref) {
  ref.watch(currentSessionProvider.select((s) => (s?.address, s?.token)));
  final session = ref.read(currentSessionProvider);
  if (session == null) return;
  final repo = ref.read(securityRepositoryProvider);
  Timer? soon;
  void run() => unawaited(repo.backupData(session).catchError((_) {}));
  void schedule() {
    soon?.cancel();
    soon = Timer(backupDelay, run);
  }

  schedule();
  final hourly = Timer.periodic(backupEvery, (_) => run());
  listenUpdates(ref, (u) => u.kind == UpdateKind.contacts, (_) => schedule());
  ref.onDispose(() {
    soon?.cancel();
    hourly.cancel();
  });
});
