import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/accounts/accounts.dart';
import 'package:koksha/core/errors.dart';
import 'package:koksha/core/messaging/messaging.dart' show dataDirProvider;
import 'package:koksha/core/secrets/secret_store.dart';
import 'package:koksha/features/security/data/security_repository.dart';
import 'package:koksha/features/security/ui/outage_banner.dart';
import 'package:koksha/features/security/ui/security_panel.dart';
import 'package:koksha/features/settings/ui/accounts_panel.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'accounts_test.dart' show session;

class FakeSecurity implements SecurityRepository {
  final calls = <String>[];
  var recovery = false;
  String? backupServer;

  @override
  Future<AccountStatus> status(Session s) async =>
      AccountStatus(recovery: recovery, backupServer: backupServer, backupSyncedAt: null, backupAuto: false);

  @override
  Future<String> enableRecovery(Session s, String password) async {
    if (password != 'secret') {
      throw const CoreError(kind: CoreErrorKind.api, apiCode: ErrorCode.unauthorized, message: '');
    }
    recovery = true;
    calls.add('enable');
    return List.generate(12, (i) => 'word$i').join(' ');
  }

  @override
  Future<void> deleteAccount(Session s, String password, {required bool eraseMessages}) async {
    if (password != 'secret') {
      throw const CoreError(kind: CoreErrorKind.api, apiCode: ErrorCode.forbidden, message: '');
    }
    calls.add('delete ${s.address} $eraseMessages');
  }

  @override
  Future<void> disableRecovery(Session s, String password) async {
    recovery = false;
    calls.add('disable');
  }

  @override
  Future<void> setBackupServer(Session s, String? server) async {
    backupServer = server;
    calls.add('backup_server $server');
  }

  @override
  Future<void> autoBackupServer(Session s) async => calls.add('auto');

  @override
  Future<Session> restoreOnBackup(
    Session old, {
    required String server,
    required String username,
    required String password,
  }) async {
    if (password != 'secret') {
      throw const CoreError(kind: CoreErrorKind.api, apiCode: ErrorCode.unauthorized, message: '');
    }
    calls.add('restore ${old.address} -> $username@$server');
    return session('$username@$server');
  }

  @override
  Future<void> keepHistory(Session old, Session next, String dataDir) async =>
      calls.add('history ${old.address} -> ${next.address}');

  @override
  Future<void> backupData(Session s) async => calls.add('data ${s.address}');

  @override
  Future<MoveOutcome> move(
    Session old, {
    required String server,
    required String username,
    required String password,
    String? invite,
  }) async {
    calls.add('move ${old.address} -> $username@$server');
    return MoveOutcome(session: session('$username@$server'), oldServerNotified: true);
  }
}

Future<ProviderContainer> pumpPanel(
  WidgetTester tester,
  FakeSecurity security, [
  Widget panel = const SecurityPanel(),
]) async {
  final cleaned = <String>[];
  final c = ProviderContainer(
    overrides: [
      securityRepositoryProvider.overrideWithValue(security),
      secretStoreProvider.overrideWithValue(MemorySecretStore()),
      dataDirProvider.overrideWith((ref) async => '/data'),
      cleanupFnProvider.overrideWithValue((s) async => cleaned.add(s.address)),
    ],
  );
  addTearDown(c.dispose);
  await c.read(accountsProvider.notifier).add(session('bob@example.org'));
  await c.read(accountsProvider.notifier).add(session('anna@example.org'));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        locale: const Locale('en'),
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: const [
          L10n.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Material(child: SingleChildScrollView(child: panel)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  testWidgets('recovery phrase: a wrong password, then the phrase is shown once', (tester) async {
    final security = FakeSecurity();
    await pumpPanel(tester, security);
    expect(find.text('Off: without the password the account is lost'), findsOneWidget);

    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'wrong');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong password'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));

    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'secret');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('1. word0'), findsOneWidget);
    expect(find.text('12. word11'), findsOneWidget);
    await tester.tap(find.text('I wrote it down'));
    await tester.pumpAndSettle();
    expect(find.text('On: you can set a new password with it'), findsOneWidget);
    expect(find.text('New phrase'), findsOneWidget);
  });

  testWidgets('backup server: first the data copy, then the choice', (tester) async {
    final security = FakeSecurity();
    await pumpPanel(tester, security);
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'backup.org');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(security.calls, ['data anna@example.org', 'backup_server backup.org']);
    expect(find.text('backup.org, the copy has not arrived yet'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('moving: the new account takes the place of the old one', (tester) async {
    final security = FakeSecurity();
    final c = await pumpPanel(tester, security);
    await tester.tap(find.text('Move').first);
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'new.org');
    await tester.enterText(fields.at(1), 'anna');
    await tester.enterText(fields.at(3), 'secret');
    await tester.ensureVisible(find.text('Move').last);
    await tester.tap(find.text('Move').last);
    await tester.pumpAndSettle();
    expect(security.calls, ['move anna@example.org -> anna@new.org', 'history anna@example.org -> anna@new.org']);
    final st = c.read(accountsProvider).value!;
    expect(st.current, 'anna@new.org');
    expect(st.accounts.map((s) => s.address), ['bob@example.org', 'anna@new.org']);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('move to the backup server: a wrong password, then history is kept', (tester) async {
    final security = FakeSecurity();
    final c = await pumpPanel(tester, security);
    final context = tester.element(find.byType(SecurityPanel));
    unawaited(showMoveToBackupDialog(context, 'b.test'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await tester.tap(find.text('Move').last);
    await tester.pumpAndSettle();
    expect(find.text('Wrong password'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.text('Move').last);
    await tester.pumpAndSettle();
    expect(security.calls, ['restore anna@example.org -> anna@b.test', 'history anna@example.org -> anna@b.test']);
    expect(c.read(accountsProvider).value!.current, 'anna@b.test');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('deleting the account: a wrong password, then it is gone here too', (tester) async {
    final security = FakeSecurity();
    final c = await pumpPanel(tester, security, const AccountsPanel());
    await tester.ensureVisible(find.text('Delete account').last);
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('nobody can take the name anna@example.org'), findsOneWidget);
    await tester.tap(find.text('Also erase all my messages and files for everyone'));
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();
    expect(find.text('Wrong password'), findsOneWidget);
    expect(security.calls, isEmpty);
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();
    expect(security.calls, ['delete anna@example.org true']);
    expect(c.read(accountsProvider).value!.accounts.map((s) => s.address), ['bob@example.org']);
    await tester.pump(const Duration(seconds: 5));
  });
}
