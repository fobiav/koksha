import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/extensions/extensions.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/extensions/ui/chat_parts.dart';
import 'package:koksha/features/extensions/ui/consent.dart';
import 'package:koksha/features/extensions/ui/extension_layer.dart';
import 'package:koksha/features/extensions/ui/extensions_panel.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_extensions.dart';

const _group = '!g@example.org';

FakeClient _client() => FakeClient()
  ..roomList = [
    const RoomItem(
      canInvite: true,
      canCreateChannels: true,
      proposals: 0,
      roomId: _group,
      kind: RoomKind.group,
      title: 'Friends',
      memberCount: 2,
      unread: 0,
      myRole: Role.member,
      peerDeleted: false,
      archived: false,
      pinned: false,
      muted: false,
      markedUnread: false,
    ),
  ]
  ..timelines = {
    _group: [message('1', 'anna@example.org', 'hi all')],
  };

void main() {
  Future<ExtensionsNotifier> open(WidgetTester tester, FakeExtensions core, Widget screen) async {
    final c = await pumpWithClient(
      tester,
      _client(),
      screen,
      overrides: [extensionsCoreProvider.overrideWithValue(core)],
    );
    final ctl = c.read(extensionsProvider.notifier)..start('');
    await tester.pump(const Duration(seconds: 13));
    expect(core.calls, contains('started'));
    core.calls.clear();
    return ctl;
  }

  testWidgets('rights are asked before the first start, and "Allow" waits', (tester) async {
    final core = FakeExtensions([
      fakeExtension(name: 'Spy', enabled: false, allowed: false, permissions: [ExtensionPermission.chatRead]),
      fakeExtension(name: 'Snow'),
    ]);
    await open(
      tester,
      core,
      const Stack(
        children: [
          SingleChildScrollView(child: ExtensionsPanel()),
          Positioned.fill(child: ExtensionLayer()),
        ],
      ),
    );
    core.push('snow', 'window', {
      'title': 'Snow window',
      'content': {'kind': 'text', 'text': 'inside'},
    });
    await tester.pumpAndSettle();
    expect(find.text('inside'), findsOneWidget);

    await tester.tap(find.byType(AppSwitch).first);
    await tester.pumpAndSettle();
    expect(find.text('Allow “Spy”?'), findsOneWidget);
    expect(find.text('Read new messages in the chats you choose'), findsOneWidget);
    // Nothing of other extensions is on the screen meanwhile.
    expect(find.text('inside'), findsNothing);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    if (find.text('Allow').evaluate().isEmpty) fail('the button worked at once');
    expect(core.calls, isEmpty);

    await tester.pump(consentPause);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(core.calls, ['allow spy rights of Spy']);
    expect(find.text('inside'), findsOneWidget);
  });

  testWidgets('a press in a window calls the function of the extension', (tester) async {
    final core = FakeExtensions([fakeExtension(name: 'Dice')]);
    await open(tester, core, const ExtensionLayer());
    core.push('dice', 'window', {
      'title': 'Dice',
      'content': {
        'kind': 'column',
        'children': [
          {
            'kind': 'button',
            'title': 'Roll',
            'onPress': {'call': 7},
          },
          {'kind': 'input', 'title': 'Sides', 'value': ''},
          {'kind': 'unknown'},
        ],
      },
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Do not type passwords here.'), findsOneWidget);
    await tester.tap(find.text('Roll'));
    expect(core.calls, ['ui dice 7 []']);
    core.push('dice', 'stopped', null);
    await tester.pumpAndSettle();
    expect(find.text('Roll'), findsNothing);
  });

  testWidgets('commands go to the extension and not to the chat', (tester) async {
    final core = FakeExtensions([
      fakeExtension(
        name: 'Weather',
        commands: const [ExtensionEntry(id: 'weather', icon: '', title: 'Weather in a city')],
        actions: const [ExtensionEntry(id: 'explain', icon: '🌍', title: 'Explain')],
      ),
    ]);
    await open(tester, core, const HomeScreen());
    await tester.tap(find.text('Friends').first);
    await tester.pumpAndSettle();

    final field = find.byType(TextField).last;
    await tester.enterText(field, '/we');
    await tester.pumpAndSettle();
    expect(find.byType(CommandHints), findsOneWidget);
    await tester.tap(find.text('Weather in a city'));
    await tester.pumpAndSettle();
    await tester.enterText(field, '/weather Riga');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(core.calls, ['command weather $_group weather [Riga]']);
    expect(find.text('/weather Riga'), findsNothing);

    // An item in the menu of a message, and a note under it.
    core.calls.clear();
    await tester.tap(find.textContaining('hi all', findRichText: true).last, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('🌍 Explain'));
    await tester.pumpAndSettle();
    expect(core.calls, ['action weather explain 1']);
    core.push('weather', 'note', {'message': '1', 'text': 'It is a greeting'});
    await tester.pumpAndSettle();
    expect(find.text('It is a greeting'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide'));
    await tester.pumpAndSettle();
    expect(find.text('It is a greeting'), findsNothing);

    // A draft gets into the empty field only.
    core.push('weather', 'draft', 'Sunny', room: _group);
    await tester.pumpAndSettle();
    expect(find.text('Sunny'), findsOneWidget);
    core.push('weather', 'draft', 'Rainy', room: _group);
    await tester.pumpAndSettle();
    expect(find.text('Rainy'), findsNothing);
  });

  testWidgets('settings declared by the extension', (tester) async {
    final core = FakeExtensions([
      fakeExtension(
        name: 'Clown',
        permissions: [ExtensionPermission.chatReact],
        fields: const [
          ExtensionField(key: 'loud', kind: ExtensionFieldKind.toggle, title: 'Loudly', options: [], value: 'false'),
          ExtensionField(key: 'who', kind: ExtensionFieldKind.text, title: 'Name', options: [], value: '"x"'),
        ],
      ),
    ]);
    await open(tester, core, const SingleChildScrollView(child: ExtensionsPanel()));
    expect(find.text('Choose the chats it works in'), findsOneWidget);
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Loudly'));
    await tester.enterText(find.byType(TextField), 'Anna');
    await tester.tap(find.text('Choose chats'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(core.calls, ['set clown loud=true', 'set clown who=Anna', 'chats clown all=false $_group']);

    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(core.items, isEmpty);
    expect(find.text('Extensions from your files will be here. Only you see them.'), findsOneWidget);
  });

  test('the guide comes with the app', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(await rootBundle.loadString(extensionGuide), contains('/* koksha-extension'));
  });

  const clown = PublicExtension(
    id: 'anna@example.org/clown',
    owner: 'anna@example.org',
    name: 'clown',
    title: 'Clown',
    description: 'Laughs',
    icon: '🤡',
    version: '1.1.0',
    at: 0,
    helpers: ['me@example.org'],
  );

  Future<void> openCatalogue(WidgetTester tester, FakeExtensions core) async {
    await open(tester, core, const SingleChildScrollView(child: ExtensionsPanel()));
    await tester.tap(find.text('Catalogue'));
    await tester.pumpAndSettle();
    core.calls.clear();
  }

  testWidgets('an extension is installed from the catalogue after the question', (tester) async {
    final core = FakeExtensions()
      ..published = [clown]
      ..offered = fakeExtension(
        name: 'Clown',
        origin: ExtensionOrigin.public,
        publisher: 'anna@example.org',
        permissions: [ExtensionPermission.chatRead],
        enabled: false,
        allowed: false,
      );
    await openCatalogue(tester, core);
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    expect(core.calls, ['offer anna@example.org clown']);
    expect(find.text('Read new messages in the chats you choose'), findsOneWidget);
    await tester.pump(consentPause);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(core.calls.skip(1), ['install anna@example.org/clown', 'allow anna@example.org/clown rights of Clown']);
  });

  testWidgets('an update that needs the same does not ask; a withdrawn one cannot be turned on', (tester) async {
    const anna = 'anna@example.org';
    final core = FakeExtensions([
      fakeExtension(name: 'Clown', origin: ExtensionOrigin.public, publisher: anna, update: '1.1.0'),
      fakeExtension(name: 'Evil', origin: ExtensionOrigin.public, publisher: anna, enabled: false, withdrawn: true),
    ])..offered = fakeExtension(name: 'Clown', origin: ExtensionOrigin.public, publisher: anna);
    await open(tester, core, const SingleChildScrollView(child: ExtensionsPanel()));
    expect(core.calls, isEmpty);
    expect(tester.widget<AppSwitch>(find.byType(AppSwitch).last).onChanged, isNull);
    await tester.tap(find.text('Update to 1.1.0'));
    await tester.pumpAndSettle();
    expect(core.calls, ['offer $anna clown', 'install $anna/clown']);
    expect(find.text('Update to 1.1.0'), findsNothing);
  });

  testWidgets('a helper publishes a new version, the owner chooses helpers', (tester) async {
    const mine = PublicExtension(
      id: 'me@example.org/dice',
      owner: 'me@example.org',
      name: 'dice',
      title: 'Dice',
      description: 'Rolls',
      icon: '🎲',
      version: '1.0.0',
      at: 0,
      helpers: [],
    );
    final core = FakeExtensions([fakeExtension(name: 'Clown')])..published = [clown, mine];
    await open(tester, core, const SingleChildScrollView(child: ExtensionsPanel()));
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish for everyone'));
    await tester.pumpAndSettle();
    expect(find.text('A new version for anna@example.org'), findsOneWidget);
    await tester.tap(find.text('Publish for everyone').last);
    await tester.pumpAndSettle();
    expect(core.calls, ['publish clown as anna@example.org']);

    await tester.tap(find.text('All extensions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catalogue'));
    await tester.pumpAndSettle();
    core.calls.clear();
    await tester.tap(find.text('Helpers'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'boris@example.org');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppCheckbox).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(core.calls, ['helpers dice boris@example.org']);
    // The hint goes away.
    await tester.pump(const Duration(seconds: 5));
  });
}
