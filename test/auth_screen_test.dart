import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/accounts/accounts.dart';
import 'package:koksha/core/errors.dart';
import 'package:koksha/core/secrets/secret_store.dart';
import 'package:koksha/features/auth/data/auth_repository.dart';
import 'package:koksha/features/auth/state/auth_controller.dart';
import 'package:koksha/features/auth/state/invite_links.dart';
import 'package:koksha/features/auth/ui/auth_screen.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'accounts_test.dart' show session;

class FakeAuth implements AuthRepository {
  FakeAuth({this.mode = RegistrationMode.open});

  final RegistrationMode mode;
  final calls = <String>[];

  @override
  String get defaultServer => 'example.org';

  @override
  Future<ServerChoice> pickServer() async =>
      ServerChoice(apiUrl: 'https://example.org/', domain: 'example.org', registration: mode);

  @override
  Future<ServerChoice> resolveServer(String input) async {
    calls.add('resolve $input');
    final host = Uri.tryParse(input)?.host ?? '';
    final domain = host.isEmpty ? input : host;
    return ServerChoice(apiUrl: 'https://$domain/', domain: domain, registration: mode);
  }

  @override
  InviteLink? parseInvite(String text) {
    final u = Uri.tryParse(text);
    if (u == null) return null;
    if (u.scheme == 'koksha' && u.host == 'join') {
      return InviteLink(server: u.queryParameters['server'] ?? '', invite: u.queryParameters['invite'] ?? '');
    }
    if (u.path != '/join') return null;
    return InviteLink(server: '${u.scheme}://${u.host}', invite: Uri.splitQueryString(u.fragment)['invite'] ?? '');
  }

  @override
  Future<Session> register({
    required ServerChoice server,
    required String username,
    required String password,
    String? invite,
  }) async {
    calls.add('register $username@${server.domain} ${invite ?? '-'}');
    if (username == 'taken') {
      throw const CoreError(kind: CoreErrorKind.api, apiCode: ErrorCode.conflict, message: '');
    }
    return session('$username@${server.domain}');
  }

  @override
  Future<Session> login({required String login, required String password}) async {
    calls.add('login $login');
    if (password != 'secret') {
      throw const CoreError(kind: CoreErrorKind.api, apiCode: ErrorCode.unauthorized, message: '');
    }
    return session(login.contains('@') ? login : '$login@example.org');
  }

  @override
  Future<Session> recoverWithPhrase({
    required String login,
    required String phrase,
    required String newPassword,
  }) async {
    calls.add('recover $login ${phrase.split(' ').length}');
    if (!phrase.startsWith('abandon')) {
      throw const CoreError(kind: CoreErrorKind.api, apiCode: ErrorCode.unauthorized, message: '');
    }
    return session('$login@example.org');
  }

  @override
  Future<Session> restore({
    required ServerChoice server,
    required String oldAddress,
    required RestoreSecretKind kind,
    required String secret,
    required String username,
    required String password,
  }) async {
    calls.add('restore $oldAddress -> $username@${server.domain} ${kind.name}');
    return session('$username@${server.domain}');
  }
}

Future<ProviderContainer> pumpAuth(WidgetTester tester, FakeAuth auth) async {
  final c = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      secretStoreProvider.overrideWithValue(MemorySecretStore()),
      logoutFnProvider.overrideWithValue((_) async {}),
      cleanupFnProvider.overrideWithValue((_) async {}),
    ],
  );
  addTearDown(c.dispose);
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
        home: const Material(child: AuthScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  test('sign-up on the offered server (the own server from "Own server")', () async {
    final c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuth()),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
      ],
    );
    addTearDown(c.dispose);
    expect((await c.read(registrationServerProvider.future)).domain, 'example.org');
    c.read(preferredServerProvider.notifier).registerOn((url: 'my.sslip.io', invite: 'abc'));
    expect(c.read(addingAccountProvider), isTrue);
    expect((await c.read(registrationServerProvider.future)).domain, 'my.sslip.io');
  });

  testWidgets('sign-up: the server is chosen automatically, the account is saved', (tester) async {
    final auth = FakeAuth();
    final c = await pumpAuth(tester, auth);
    expect(find.text('Server: example.org'), findsOneWidget);
    expect(find.text('INVITE CODE'), findsNothing);

    await tester.enterText(find.byType(TextField).at(0), 'Anna');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.pump();
    expect(find.text('Your address: anna@example.org'), findsOneWidget);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(auth.calls, ['register Anna@example.org -']);
    expect(c.read(currentSessionProvider)?.address, 'Anna@example.org');
  });

  testWidgets('sign-up: a taken name and the invite code field', (tester) async {
    final auth = FakeAuth(mode: RegistrationMode.invite);
    await pumpAuth(tester, auth);
    expect(find.text('INVITE CODE'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'taken');
    await tester.enterText(find.byType(TextField).at(1), 'CODE');
    await tester.enterText(find.byType(TextField).at(2), 'password');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(auth.calls, ['register taken@example.org CODE']);
    expect(find.text('This name is taken'), findsOneWidget);
  });

  testWidgets('sign-up by an invite link pasted into the server field', (tester) async {
    final auth = FakeAuth(mode: RegistrationMode.invite);
    await pumpAuth(tester, auth);
    await tester.tap(find.text('Another server'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'https://pc-a.relay.org/join#invite=abc');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(auth.calls.last, 'resolve https://pc-a.relay.org');
    expect(find.text('Server: pc-a.relay.org'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'abc'), findsOneWidget);
  });

  testWidgets('login: a wrong password, then a successful login', (tester) async {
    final auth = FakeAuth();
    final c = await pumpAuth(tester, auth);
    await tester.tap(find.text('Log in').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'boris');
    await tester.enterText(find.byType(TextField).at(1), 'wrong');
    await tester.tap(find.text('Log in').last);
    await tester.pumpAndSettle();
    expect(find.text('Wrong name or password'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'secret');
    await tester.tap(find.text('Log in').last);
    await tester.pumpAndSettle();
    expect(c.read(currentSessionProvider)?.address, 'boris@example.org');
  });

  testWidgets('"Forgot password?": a new password by the phrase, the account is saved', (tester) async {
    final auth = FakeAuth();
    final c = await pumpAuth(tester, auth);
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('New password with the phrase'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'anna');
    await tester.enterText(fields.at(1), 'wrong words');
    await tester.enterText(fields.at(2), 'new');
    await tester.ensureVisible(find.text('Change password and log in'));
    await tester.pump();
    await tester.tap(find.text('Change password and log in'));
    await tester.pumpAndSettle();
    expect(find.text('The phrase does not match this account'), findsOneWidget);

    await tester.enterText(fields.at(1), List.filled(12, 'abandon').join(' '));
    await tester.ensureVisible(find.text('Change password and log in'));
    await tester.pump();
    await tester.tap(find.text('Change password and log in'));
    await tester.pumpAndSettle();
    expect(auth.calls.last, 'recover anna 12');
    expect(c.read(currentSessionProvider)?.address, 'anna@example.org');
  });

  testWidgets('restoring on the backup server by the phrase', (tester) async {
    final auth = FakeAuth();
    final c = await pumpAuth(tester, auth);
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home server gone? Restore on the backup one'));
    await tester.pumpAndSettle();

    var fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'backup.org');
    await tester.enterText(fields.at(1), 'anna@old.org');
    await tester.tap(find.text('Phrase'));
    await tester.pumpAndSettle();
    fields = find.byType(TextField);
    await tester.enterText(fields.at(2), 'words of the phrase');
    await tester.enterText(fields.at(3), 'anna');
    await tester.enterText(fields.at(4), 'new');
    await tester.ensureVisible(find.text('Restore'));
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(auth.calls.last, 'restore anna@old.org -> anna@backup.org phrase');
    expect(c.read(currentSessionProvider)?.address, 'anna@backup.org');
  });

  testWidgets('a link from the system opens sign-up with the code', (tester) async {
    final auth = FakeAuth(mode: RegistrationMode.invite);
    final c = await pumpAuth(tester, auth);
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(openInviteLink(c.read, 'not a link'), isFalse);
    expect(openInviteLink(c.read, 'koksha://join?server=https%3A%2F%2Fpc.example.net&invite=QQ12'), isTrue);
    await tester.pumpAndSettle();
    expect(c.read(addingAccountProvider), isTrue);
    expect(find.text('Server: pc.example.net'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'QQ12'), findsOneWidget);
  });

  test('Linux: .desktop opens koksha:// with this app', () {
    final entry = linuxDesktopEntry('/opt/koksha/koksha');
    expect(entry, contains('Exec="/opt/koksha/koksha" %u'));
    expect(entry, contains('MimeType=x-scheme-handler/koksha;'));
  });
}
