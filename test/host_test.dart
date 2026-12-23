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
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

class FakeHost implements HostRepository {
  final calls = <String>[];
  String? direct;
  HostInfo? running;

  @override
  int get defaultPort => 3000;

  @override
  String newInvite() => 'code';

  @override
  Future<String> dataDir() async => '/tmp/host';

  @override
  String get defaultRelay => 'https://relay.example';

  @override
  Future<String> relayDomain(String relay) async {
    calls.add('domain $relay');
    if (relay.contains('plain')) {
      throw const CoreError(kind: CoreErrorKind.notRelay, message: '');
    }
    return 'pc-abc.relay.example';
  }

  @override
  Future<HostInfo> start(HostSettings s) async {
    calls.add('start ${s.domain}:${s.port} ${s.invite} ${s.relay ?? '-'}');
    final lan = 'http://192.168.1.5:${s.port}';
    return running = HostInfo(
      url: s.relay != null ? 'https://${s.domain}' : lan,
      lanUrl: lan,
      relayed: s.relay != null,
      direct: direct,
      domain: s.domain,
      invite: s.invite,
      inviteLink: 'koksha://join?server=x&invite=${s.invite}',
    );
  }

  @override
  Future<void> stop() async {
    running = null;
    calls.add('stop');
  }

  @override
  HostInfo? status() {
    final r = running;
    if (r == null) return null;
    return HostInfo(
      url: r.url,
      lanUrl: r.lanUrl,
      relayed: r.relayed,
      direct: direct,
      domain: r.domain,
      invite: r.invite,
      inviteLink: r.inviteLink,
    );
  }
}

Future<ProviderContainer> pumpCard(
  WidgetTester tester,
  FakeHost host,
  SecretStore store,
  List<String> registered,
) async {
  final c = ProviderContainer(
    overrides: [hostRepositoryProvider.overrideWithValue(host), secretStoreProvider.overrideWithValue(store)],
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
        home: Material(child: HostCard(onRegister: (url, invite) => registered.add('$url $invite'))),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  testWidgets('create, start, invite, stop; after a restart the server starts by itself', (tester) async {
    final host = FakeHost();
    final store = MemorySecretStore();
    final registered = <String>[];
    await pumpCard(tester, host, store, registered);

    await tester.tap(find.text('Create a server'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My network only'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Home');
    await tester.enterText(fields.at(1), 'Not an address');
    await tester.ensureVisible(find.text('Create and start'));
    await tester.tap(find.text('Create and start'));
    await tester.pumpAndSettle();
    expect(find.text('The address is Latin letters and digits with a dot, for example home.lan'), findsOneWidget);
    await tester.enterText(fields.at(1), 'Home.Lan');
    await tester.ensureVisible(find.text('Create and start'));
    await tester.tap(find.text('Create and start'));
    await tester.pumpAndSettle();

    expect(host.calls, ['start home.lan:3000 code -']);
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('home.lan · http://192.168.1.5:3000'), findsOneWidget);
    await tester.tap(find.text('Sign up on it'));
    expect(registered, ['http://192.168.1.5:3000 code']);

    // The app was closed with the server running: at the next start it comes up
    // by itself.
    final again = ProviderContainer(
      overrides: [hostRepositoryProvider.overrideWithValue(host), secretStoreProvider.overrideWithValue(store)],
    );
    addTearDown(again.dispose);
    expect((await again.read(hostProvider.future)).info?.domain, 'home.lan');

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('Stopped'), findsOneWidget);
    expect(host.calls.last, 'stop');

    final third = ProviderContainer(
      overrides: [hostRepositoryProvider.overrideWithValue(host), secretStoreProvider.overrideWithValue(store)],
    );
    addTearDown(third.dispose);
    final st = await third.read(hostProvider.future);
    expect(st.info, isNull);
    expect(st.choice?.name, 'Home');
  });

  testWidgets('through a relay: a domain from the key, a wrong relay is an error in the window', (tester) async {
    final host = FakeHost();
    await pumpCard(tester, host, MemorySecretStore(), []);
    await tester.tap(find.text('Create a server'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), 'https://plain.example');
    await tester.ensureVisible(find.text('Create and start'));
    await tester.tap(find.text('Create and start'));
    await tester.pumpAndSettle();
    expect(find.text('This server does not work as a relay'), findsOneWidget);

    await tester.enterText(fields.at(1), 'https://relay.example');
    await tester.ensureVisible(find.text('Create and start'));
    await tester.tap(find.text('Create and start'));
    await tester.pumpAndSettle();
    expect(host.calls.last, 'start pc-abc.relay.example:3000 code https://relay.example');
    expect(find.text('pc-abc.relay.example · https://pc-abc.relay.example'), findsOneWidget);
    expect(find.textContaining('Reachable from the internet through https://relay.example'), findsOneWidget);

    // The router forwarded the port: the line updates itself.
    expect(find.textContaining('No direct access'), findsOneWidget);
    host.direct = 'https://1-2-3-4.sslip.io';
    await tester.pump(const Duration(seconds: 31));
    expect(find.text('Direct access through the router: https://1-2-3-4.sslip.io'), findsOneWidget);
  });
}
