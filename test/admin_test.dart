import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/navigation.dart';
import 'package:koksha/core/messaging/outage.dart';
import 'package:koksha/core/rust/bridge/client/admin.dart';
import 'package:koksha/features/admin/ui/admin_panel.dart';
import 'package:koksha/features/security/ui/outage_banner.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

const _panel = Material(child: SingleChildScrollView(child: AdminPanel()));

void main() {
  testWidgets('settings: only changed ones are saved', (tester) async {
    final client = FakeClient()
      ..settings = const [
        ServerSettingItem(
          key: 'X_REGISTRATION',
          help: '',
          kind: ServerSettingKind.choice,
          value: 'invite',
          set_: true,
          choices: ['open', 'invite', 'closed'],
        ),
        ServerSettingItem(
          key: 'X_TELEGRAM_TOKEN',
          help: '',
          kind: ServerSettingKind.secret,
          value: '',
          set_: true,
          choices: [],
        ),
        ServerSettingItem(
          key: 'X_MIRRORS',
          help: '',
          kind: ServerSettingKind.switch_,
          value: 'on',
          set_: true,
          choices: [],
        ),
        ServerSettingItem(
          key: 'X_NEW_ONE',
          help: 'unknown to the app',
          kind: ServerSettingKind.text,
          value: '',
          set_: false,
          choices: [],
        ),
      ];
    await pumpWithClient(tester, client, _panel);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('By code'), findsOneWidget);
    expect(find.text('Set. Enter a new value to replace it'), findsOneWidget);
    expect(find.text('unknown to the app'), findsOneWidget);

    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(client.calls, contains('set X_MIRRORS=off'));
    expect(client.calls.where((c) => c.startsWith('set ')), hasLength(1));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('settings: the received reports are opened beside the address they come to', (tester) async {
    final client = FakeClient()
      ..reportsAddress = 'me@example.org'
      ..settings = const [
        ServerSettingItem(
          key: 'KOKSHA_REPORTS_TO',
          help: '',
          kind: ServerSettingKind.text,
          value: 'me@example.org',
          set_: true,
          choices: [],
        ),
      ];
    final c = await pumpWithClient(tester, client, _panel);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Open'));
    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(c.read(navigationProvider), AppSection.reports);
  });

  testWidgets('servers: trusting and no longer trusting', (tester) async {
    KnownServerItem server(String domain, {bool trusted = false}) =>
        KnownServerItem(domain: domain, open: false, lastOkAt: 1, mirrors: false, telegram: false, trusted: trusted);
    final client = FakeClient()
      ..settings = const [
        ServerSettingItem(
          key: 'KOKSHA_TRUSTED',
          help: '',
          kind: ServerSettingKind.list,
          value: 'one.test',
          set_: true,
          choices: [],
        ),
      ]
      ..servers = KnownServerList(
        servers: [server('one.test', trusted: true), server('two.test')],
        mirrorsHere: 0,
        backedUp: 0,
      );
    await pumpWithClient(tester, client, _panel);
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    expect(find.textContaining('trusted ·'), findsOneWidget);

    Future<void> settle() async {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Trust'));
    await settle();
    expect(client.calls, contains('set KOKSHA_TRUSTED=one.test, two.test'));
    await tester.tap(find.byTooltip('Stop trusting'));
    await settle();
    expect(client.calls, contains('set KOKSHA_TRUSTED='));

    await tester.enterText(find.byType(TextField).first, 'New.test');
    await tester.tap(find.text('This is my server, trust it'));
    await tester.pump();
    await tester.tap(find.text('Introduce'));
    await settle();
    expect(client.calls, containsAllInOrder(['server new.test', 'set KOKSHA_TRUSTED=one.test, new.test']));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('users: rights and blocking, not for oneself', (tester) async {
    ServerUserItem user(String name) => ServerUserItem(
      username: name,
      displayName: name,
      createdAt: 0,
      files: 1024,
      admin: false,
      disabled: false,
      canInvite: true,
    );
    final client = FakeClient()..users = [user('me'), user('boris')];
    await pumpWithClient(tester, client, _panel);
    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('More'), findsOneWidget);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close login').last);
    await tester.pumpAndSettle();
    expect(client.calls, contains('user boris admin=null disabled=true'));
  });

  testWidgets('outage: a short one is waited out, a long one offers the backup server', (tester) async {
    int ago(Duration d) => DateTime.now().subtract(d).millisecondsSinceEpoch;
    final client = FakeClient()..outageNow = Outage(since: ago(const Duration(hours: 1)), backup: 'b.test');
    await pumpWithClient(tester, client, const ConnectionBanner());
    expect(find.text('Connecting…'), findsOneWidget);
    expect(find.text('Move to the backup'), findsNothing);

    client
      ..outageNow = Outage(since: ago(const Duration(hours: 30)), backup: 'b.test')
      ..backupAnswers = true;
    await tester.pump(const Duration(minutes: 3));
    await tester.pump();
    expect(find.text('Move to the backup'), findsOneWidget);

    // Both are silent: probably it is the network of this device.
    client.backupAnswers = false;
    await tester.pump(const Duration(minutes: 3));
    await tester.pump();
    expect(find.text('Move to the backup'), findsNothing);
  });
}
