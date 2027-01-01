import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/errors.dart';
import 'package:koksha/core/secrets/secret_store.dart';
import 'package:koksha/features/servers/data/host_repository.dart';
import 'package:koksha/features/servers/state/host_server.dart';
import 'package:koksha/features/servers/ui/host_card.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

class FakeHost implements HostRepository {
  final calls = <String>[];
  final running = <String, HostInfo>{};

  /// Ports held by other programs.
  final taken = <int>{};
  String? direct;
  var _codes = 0;

  @override
  String newCode() => 'code${++_codes}';

  @override
  Future<String> dataDir(String folder) async => '/$folder';

  @override
  String get defaultRelay => 'https://relay.example';

  @override
  Future<String> relayDomain(String dataDir, String relay) async {
    if (relay.contains('plain')) {
      throw const CoreError(kind: CoreErrorKind.notRelay, message: '');
    }
    return 'pc-abc.relay.example';
  }

  HostInfo _info(HostSettings s, int port) => HostInfo(
    url: s.relay != null ? 'https://${s.domain}' : 'http://192.168.1.5:$port',
    lanUrl: 'http://192.168.1.5:$port',
    port: port,
    relayed: s.relay != null,
    direct: direct,
    domain: s.domain,
    invite: s.invite,
    inviteLink: 'koksha://join?server=x&invite=${s.invite}',
  );

  @override
  Future<HostInfo> start(HostSettings s) async {
    calls.add('start ${s.dataDir} ${s.domain}:${s.port} ${s.relay ?? '-'}');
    final busy = {...taken, for (final r in running.values) r.port};
    if (busy.contains(s.port)) throw CoreError(kind: CoreErrorKind.portTaken, message: '${s.port}');
    var port = s.port ?? 3000;
    while (busy.contains(port)) {
      port++;
    }
    return running[s.dataDir] = _info(s, port);
  }

  @override
  Future<void> stop(String dataDir) async {
    running.remove(dataDir);
    calls.add('stop $dataDir');
  }

  @override
  Future<void> delete(String dataDir) async {
    running.remove(dataDir);
    calls.add('delete $dataDir');
  }

  @override
  HostInfo? status(String dataDir) {
    final r = running[dataDir];
    if (r == null) return null;
    return HostInfo(
      url: r.url,
      lanUrl: r.lanUrl,
      port: r.port,
      relayed: r.relayed,
      direct: direct,
      domain: r.domain,
      invite: r.invite,
      inviteLink: r.inviteLink,
    );
  }
}

ProviderContainer containerOf(FakeHost host, SecretStore store) {
  final c = ProviderContainer(
    overrides: [hostRepositoryProvider.overrideWithValue(host), secretStoreProvider.overrideWithValue(store)],
  );
  addTearDown(c.dispose);
  return c;
}

Future<ProviderContainer> pumpCard(
  WidgetTester tester,
  FakeHost host,
  SecretStore store,
  List<String> registered,
) async {
  final c = containerOf(host, store);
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
        home: Material(
          child: SingleChildScrollView(child: HostSection(onRegister: (url, invite) => registered.add('$url $invite'))),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

Future<void> press(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).last);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Finder fieldOf(String label) =>
    find.descendant(of: find.widgetWithText(AppTextField, label.toUpperCase()), matching: find.byType(TextField));

void main() {
  testWidgets('run, sign up, stop; after a restart the server starts by itself', (tester) async {
    final host = FakeHost();
    final store = MemorySecretStore();
    final registered = <String>[];
    await pumpCard(tester, host, store, registered);

    await press(tester, 'Run locally');
    await press(tester, 'My network only');
    await tester.enterText(fieldOf('Name'), 'Home');
    await tester.enterText(fieldOf('Server address'), 'Not an address');
    await press(tester, 'Run');
    expect(find.text('The address is Latin letters and digits with a dot, for example home.lan'), findsOneWidget);
    await tester.enterText(fieldOf('Server address'), 'Home.Lan');
    await press(tester, 'Run');

    expect(host.calls, ['start /hosts/code1 home.lan:null -']);
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('home.lan, my network only'), findsOneWidget);
    await press(tester, 'Sign up on it');
    expect(registered, ['http://192.168.1.5:3000 code2']);

    // The app was closed with the server running: at the next start it comes up
    // by itself, on the same port.
    host.running.clear();
    final again = await containerOf(host, store).read(hostProvider.future);
    expect(again.single.info?.domain, 'home.lan');
    expect(host.calls.last, 'start /hosts/code1 home.lan:3000 -');

    await press(tester, 'Stop');
    expect(find.text('Stopped'), findsOneWidget);
    expect(host.calls.last, 'stop /hosts/code1');
    final third = await containerOf(host, store).read(hostProvider.future);
    expect(third.single.info, isNull);
    expect(third.single.choice.name, 'Home');
  });

  testWidgets('a taken port is corrected in the window and leaves nothing behind', (tester) async {
    final host = FakeHost()..taken.add(3000);
    final store = MemorySecretStore();
    final c = await pumpCard(tester, host, store, []);
    await press(tester, 'Run locally');
    await press(tester, 'My network only');
    await tester.enterText(fieldOf('Port'), '3000');
    await press(tester, 'Run');
    expect(
      find.text('Port 3000 is taken by another program. Enter another one or leave the field empty.'),
      findsOneWidget,
    );
    expect(host.calls.last, startsWith('delete /hosts/'));
    expect(c.read(hostProvider).value, isEmpty);

    await tester.enterText(fieldOf('Port'), '');
    await press(tester, 'Run');
    expect(c.read(hostProvider).value!.single.choice.port, 3001);
  });

  testWidgets('a port taken later: a free one by a button; several servers; deleting', (tester) async {
    final host = FakeHost();
    final store = MemorySecretStore();
    final before = containerOf(host, store);
    await before.read(hostProvider.notifier).create(name: 'One', domain: 'one.lan');
    await before.read(hostProvider.notifier).create(name: 'Two', domain: 'two.lan');
    expect(host.running.values.map((r) => r.port), [3000, 3001]);

    host.running.clear();
    host.taken.add(3001);
    final c = await pumpCard(tester, host, store, []);
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('Did not start'), findsOneWidget);
    expect(find.text('Port 3001 is taken by another program. Koksha can take a free one.'), findsOneWidget);
    await press(tester, 'Take a free port');
    expect(find.text('Running'), findsNWidgets(2));
    expect(c.read(hostProvider).value!.last.choice.port, 3002);

    await press(tester, 'Delete');
    expect(find.textContaining('“Two” and everything on it'), findsOneWidget);
    await press(tester, 'Cancel');
    expect(find.text('Two'), findsOneWidget);
    await press(tester, 'Delete');
    await press(tester, 'Delete');
    expect(find.text('Two'), findsNothing);
    expect(host.calls.last, startsWith('delete /hosts/'));
    expect((await containerOf(host, store).read(hostProvider.future)).single.choice.name, 'One');
  });

  test('the only server of an earlier version stays where it was', () async {
    final host = FakeHost();
    final store = MemorySecretStore();
    await store.write(
      'host.v1',
      '{"name":"Home","domain":"pc-1.relay.example","port":3000,"invite":"abc","relay":"https://relay.example","on":true}',
    );
    // Behind a relay nobody sees the port, so a taken one is changed at once.
    host.taken.add(3000);
    final s = (await containerOf(host, store).read(hostProvider.future)).single;
    expect(s.info?.port, 3001);
    expect(s.choice.folder, 'host');
    expect(s.choice.invite, 'abc');
    expect(await store.read('host.v1'), isNull);
    expect(await store.read('host.v2'), isNotNull);
  });

  testWidgets('through a relay: a domain from the key, a wrong relay is an error in the window', (tester) async {
    final host = FakeHost();
    await pumpCard(tester, host, MemorySecretStore(), []);
    await press(tester, 'Run locally');
    await tester.enterText(fieldOf('Relay'), 'https://plain.example');
    await press(tester, 'Run');
    expect(find.text('This server does not work as a relay'), findsOneWidget);

    await tester.enterText(fieldOf('Relay'), 'https://relay.example');
    await press(tester, 'Run');
    expect(host.calls.last, endsWith('pc-abc.relay.example:null https://relay.example'));
    expect(find.text('pc-abc.relay.example, over the internet'), findsOneWidget);

    // The router forwarded the port: the line updates itself.
    expect(find.textContaining('No direct access'), findsOneWidget);
    host.direct = 'https://1-2-3-4.sslip.io';
    await tester.pump(const Duration(seconds: 31));
    expect(find.text('Direct access through the router: https://1-2-3-4.sslip.io'), findsOneWidget);
  });
}
