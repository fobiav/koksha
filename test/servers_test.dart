import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/accounts/accounts.dart';
import 'package:koksha/core/errors.dart';
import 'package:koksha/core/rust/bridge/client/admin.dart' show ServerSettingKind;
import 'package:koksha/core/secrets/secret_store.dart';
import 'package:koksha/features/servers/data/deploy_repository.dart';
import 'package:koksha/features/servers/state/deploy_job.dart';
import 'package:koksha/features/servers/state/my_servers.dart';
import 'package:koksha/features/servers/ui/servers_screen.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

const _installed = Installed(
  url: 'https://1-2-3-4.sslip.io',
  domain: '1-2-3-4.sslip.io',
  registration: 'invite',
  invite: 'abc123',
  calls: true,
);

class FakeDeploy implements DeployRepository {
  final runs = <String>[];
  final downloads = <String>[];
  CoreError? failWith;
  InstallOptions? lastOptions;

  @override
  InstallOptions simpleOptions(String host) => InstallOptions(
    domain: '${host.replaceAll('.', '-')}.sslip.io',
    name: 'Koksha',
    registration: 'invite',
    mode: Mode.docker,
    caddy: true,
    voice: true,
    port: 3000,
    memLimit: '150m',
    autoUpdate: true,
    settings: const [],
  );

  @override
  List<ServerParam> serverParams() => const [
    ServerParam(env: 'KOKSHA_FILE_MAX_MB', defaultValue: '100', help: '', kind: ServerSettingKind.number, choices: []),
  ];

  @override
  List<String> steps(DeployAction action, {bool ownImage = false}) => switch (action) {
    DeployAction.backup => ['check', 'backup', 'done'],
    _ => ['check', 'start', 'done'],
  };

  @override
  Future<String> hostKey(String host, int port) async => 'SHA256:testkey';

  @override
  Stream<DeployEvent> run(SshLogin login, DeployAction action, {InstallOptions? options}) async* {
    runs.add('${action.name} ${login.user}@${login.host}:${login.port} ${login.password} ${login.hostKey}');
    lastOptions = options;
    yield const DeployEvent(kind: DeployEventKind.step, text: 'check');
    yield const DeployEvent(kind: DeployEventKind.log, text: 'checking');
    if (failWith != null) {
      yield DeployEvent(kind: DeployEventKind.failed, text: '', error: failWith);
      return;
    }
    yield const DeployEvent(kind: DeployEventKind.step, text: 'start');
    yield DeployEvent(
      kind: DeployEventKind.done,
      text: '',
      outcome: DeployOutcome(
        hostKey: 'SHA256:testkey',
        installed: action == DeployAction.backup ? null : _installed,
        backup: action == DeployAction.backup
            ? BackedUp(backup: '/opt/koksha/backups/b.tar.gz', size: BigInt.from(10))
            : null,
      ),
    );
  }

  @override
  Future<BigInt> download(SshLogin login, String remotePath, String localPath) async {
    downloads.add('$remotePath -> $localPath');
    return BigInt.from(10);
  }

  @override
  Future<String> backupDir() async => '/tmp/downloads';
}

ProviderContainer _container(FakeDeploy deploy, [MemorySecretStore? store]) {
  final c = ProviderContainer(
    overrides: [
      deployRepositoryProvider.overrideWithValue(deploy),
      secretStoreProvider.overrideWithValue(store ?? MemorySecretStore()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

const _login = SshLogin(host: '1.2.3.4', port: 22, user: 'root', password: 'pw', hostKey: 'SHA256:testkey');

Future<void> _pump(WidgetTester tester, ProviderContainer c) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
        home: const Material(child: ServersScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _field(String label) =>
    find.descendant(of: find.widgetWithText(AppTextField, label.toUpperCase()), matching: find.byType(TextField));

void main() {
  test('own servers are saved without the password, one VPS is one entry', () async {
    final store = MemorySecretStore();
    final c = _container(FakeDeploy(), store);
    final n = c.read(myServersProvider.notifier);
    await n.put(MyServer.from(_login, 'SHA256:a', _installed));
    await n.put(MyServer.from(_login, 'SHA256:b', _installed));
    expect(c.read(myServersProvider).value, hasLength(1));
    expect(c.read(myServersProvider).value!.single.hostKey, 'SHA256:b');
    final raw = store.values[MyServersController.storageKey]!;
    expect(raw, isNot(contains('pw')));

    final again = _container(FakeDeploy(), store);
    final list = await again.read(myServersProvider.future);
    expect(list.single.invite, 'abc123');
    await again.read(myServersProvider.notifier).remove(list.single.id);
    expect(again.read(myServersProvider).value, isEmpty);
  });

  test('installation: steps, the result is saved in "Own server"', () async {
    final deploy = FakeDeploy();
    final c = _container(deploy);
    final result = await c
        .read(deployJobProvider.notifier)
        .start(_login, DeployAction.install, options: deploy.simpleOptions('1.2.3.4'));
    expect(result.status, DeployStatus.done);
    expect(result.log, ['checking']);
    expect(result.outcome!.installed!.invite, 'abc123');
    final saved = await c.read(myServersProvider.future);
    expect(saved.single.url, 'https://1-2-3-4.sslip.io');
  });

  test('a backup is downloaded to the downloads folder', () async {
    final deploy = FakeDeploy();
    final c = _container(deploy);
    final result = await c.read(deployJobProvider.notifier).start(_login, DeployAction.backup);
    expect(result.status, DeployStatus.done);
    expect(result.savedTo, endsWith('1.2.3.4-b.tar.gz'));
    expect(deploy.downloads.single, startsWith('/opt/koksha/backups/b.tar.gz -> /tmp/downloads'));
  });

  test('a task error gets into the state', () async {
    final deploy = FakeDeploy()..failWith = const CoreError(kind: CoreErrorKind.sshAuth, message: '');
    final c = _container(deploy);
    final result = await c.read(deployJobProvider.notifier).start(_login, DeployAction.status);
    expect(result.status, DeployStatus.failed);
    expect((result.error! as CoreError).kind, CoreErrorKind.sshAuth);
    expect(result.current, 0);
    expect(await c.read(myServersProvider.future), isEmpty);
  });

  testWidgets('wizard: login, key, simple mode, installation, sign-up', (tester) async {
    final deploy = FakeDeploy();
    final c = _container(deploy);
    await _pump(tester, c);

    await tester.tap(find.text('Install on your server'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('VPS address'), '1.2.3.4');
    await tester.enterText(_field('Password'), 'pw');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('SHA256:testkey'), findsOneWidget);
    await tester.tap(find.text('The key is right'));
    await tester.pumpAndSettle();

    expect(find.text('1-2-3-4.sslip.io'), findsOneWidget);
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();

    expect(deploy.runs.single, 'install root@1.2.3.4:22 pw SHA256:testkey');
    expect(deploy.lastOptions!.domain, '1-2-3-4.sslip.io');
    expect(deploy.lastOptions!.image, isNull);
    expect(find.text('The server is running: https://1-2-3-4.sslip.io'), findsOneWidget);
    expect(find.text('Code for the first account: abc123'), findsOneWidget);

    await tester.tap(find.text('Sign up on it'));
    await tester.pumpAndSettle();
    expect(c.read(preferredServerProvider), (url: 'https://1-2-3-4.sslip.io', invite: 'abc123'));
    expect(c.read(addingAccountProvider), isTrue);
    // The list of own servers already has the new one.
    expect(find.text('1-2-3-4.sslip.io'), findsOneWidget);
  });

  testWidgets('the advanced mode passes server settings', (tester) async {
    final deploy = FakeDeploy();
    final c = _container(deploy);
    await _pump(tester, c);
    await tester.tap(find.text('Install on your server'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('VPS address'), 'vps.example.org');
    await tester.enterText(_field('Password'), 'pw');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The key is right'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.enterText(_field('Largest file, MB'), '500');
    await tester.enterText(_field('Own Docker image'), 'example/koksha');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Install'));
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    final o = deploy.lastOptions!;
    expect(o.registration, 'open');
    expect(o.image, 'example/koksha');
    expect(o.settings, [('KOKSHA_FILE_MAX_MB', '500')]);
  });
}
