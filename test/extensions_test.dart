import 'dart:convert';

import 'package:flutter/gestures.dart' show PointerDeviceKind, kSecondaryButton;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_root.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/extensions/extensions.dart';
import 'package:koksha/core/feel/feel.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/sound/sound_themes.dart';
import 'package:koksha/features/chats/ui/composer_hints.dart';
import 'package:koksha/features/extensions/ui/consent.dart';
import 'package:koksha/features/extensions/ui/extension_layer.dart';
import 'package:koksha/features/extensions/ui/extension_page.dart';
import 'package:koksha/features/extensions/ui/extensions_panel.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/custom_theme.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:koksha/ui/theme/tokens.dart';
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
      unused: false,
      archived: false,
      pinned: false,
      muted: false,
      markedUnread: false,
      mentioned: false,
      mentionsQuiet: false,
      groupMentionsQuiet: false,
    ),
  ]
  ..timelines = {
    _group: [message('1', 'anna@example.org', 'hi all')],
  };

void main() {
  Future<ExtensionsNotifier> open(
    WidgetTester tester,
    FakeExtensions core,
    Widget screen, {
    List<Override> overrides = const [],
  }) async {
    final c = await pumpWithClient(
      tester,
      _client(),
      screen,
      overrides: [extensionsCoreProvider.overrideWithValue(core), ...overrides],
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

  testWidgets('remote control: only the one with the right hears of it and turns its knobs', (tester) async {
    final core = FakeExtensions([
      fakeExtension(name: 'Tuner', permissions: [ExtensionPermission.control]),
      fakeExtension(name: 'Snow'),
    ]);
    var role = 'controlling';
    final ctl = await open(
      tester,
      core,
      const SizedBox.shrink(),
      overrides: [
        controlReportProvider.overrideWith((_) => {'role': role, 'stats': null}),
      ],
    );
    final c = ProviderScope.containerOf(tester.element(find.byType(SizedBox).first));
    core.push('tuner', 'control', {'cursor': 'mine', 'kbps': 5000000, 'size': 'big', 'overlay': true});
    await tester.pump();
    expect(
      c.read(controlTuningProvider),
      const ControlTuning(cursor: ControlCursor.mine, screen: ScreenTuning(kbps: 30000), overlay: true),
    );
    role = 'watching';
    c.invalidate(controlReportProvider);
    await tester.pump();
    expect(core.calls.single, 'event tuner control {"role":"watching","stats":null}');
    core.calls.clear();
    // Turned off: everything is as usual again.
    ctl.enable('tuner', on: false);
    await tester.pump();
    expect(c.read(controlTuningProvider), const ControlTuning());
    core.calls.clear();
    c.invalidate(controlReportProvider);
    await tester.pump();
    expect(core.calls, isEmpty);
  });

  testWidgets('a panel over the chats: a line, a card, a press', (tester) async {
    final core = FakeExtensions([fakeExtension(name: 'Weather')]);
    final ctl = await open(tester, core, const HomeScreen());
    core.push('weather', 'panel', {
      'icon': 'sun',
      'title': '+4°',
      'text': 'Riga\nand more',
      'side': 'wind 3 m/s',
      'onPress': {'call': 7},
    });
    await tester.pumpAndSettle();
    expect(find.text('Riga and more'), findsOneWidget, reason: 'one line only');
    final line = tester.getSize(find.byType(AppInfoPanel)).height;
    await tester.tap(find.byType(AppInfoPanel));
    expect(core.calls, ['ui weather 7 []']);

    core.push('weather', 'panel', {
      'icon': 'rain',
      'title': '+5°',
      'text': 'Riga',
      'cells': [
        {'top': '12:00', 'icon': 'rain', 'bottom': '+6°'},
        {'top': '15:00', 'icon': 'nothing', 'bottom': 1},
        'junk',
      ],
    });
    await tester.pumpAndSettle();
    expect(find.text('12:00'), findsOneWidget);
    expect(tester.getSize(find.byType(AppInfoPanel)).height, greaterThan(line));

    core.push('weather', 'panel', {'icon': 'sun'});
    await tester.pumpAndSettle();
    expect(find.byType(AppInfoPanel), findsNothing, reason: 'nothing to read in it');
    core.push('weather', 'panel', {'text': 'Riga'});
    await tester.pumpAndSettle();
    expect(find.byType(AppInfoPanel), findsOneWidget);
    core.push('weather', 'stopped', null);
    await tester.pumpAndSettle();
    expect(find.byType(AppInfoPanel), findsNothing);
    expect(ctl, isNotNull);
  });

  testWidgets('a command is chosen with the arrows', (tester) async {
    final core = FakeExtensions([
      fakeExtension(
        name: 'Games',
        commands: [for (var n = 1; n <= 12; n++) ExtensionEntry(id: 'game$n', icon: '', title: 'Game number $n')],
      ),
    ]);
    await open(tester, core, const HomeScreen());
    await tester.tap(find.text('Friends').first);
    await tester.pumpAndSettle();
    final field = find.byType(TextField).last;
    String typed() => tester.widget<TextField>(field).controller!.text;
    String marked() => tester
        .widget<AppListTile>(
          find.descendant(
            of: find.byType(ComposerHints),
            matching: find.byWidgetPredicate((w) => w is AppListTile && w.selected),
          ),
        )
        .title
        .split(' ')
        .last;
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    await tester.enterText(field, '/');
    await tester.pumpAndSettle();
    expect(marked(), '/game1');
    await press(LogicalKeyboardKey.arrowDown);
    await press(LogicalKeyboardKey.arrowDown);
    expect(marked(), '/game3');
    await press(LogicalKeyboardKey.enter);
    expect(typed(), '/game3 ');
    expect(core.calls, isEmpty, reason: 'chosen, not run yet');

    // Up from the first goes to the last, and the list scrolls to it.
    await tester.enterText(field, '/ga');
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.arrowUp);
    expect(marked(), '/game12');
    expect(find.textContaining('/game12').hitTestable(), findsOneWidget);
    await press(LogicalKeyboardKey.tab);
    expect(typed(), '/game12 ');

    // Hidden with Escape until something else is typed.
    await tester.enterText(field, '/game');
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.escape);
    expect(
      find.byType(AppListTile).evaluate().where((e) => (e.widget as AppListTile).title.contains('/game')),
      isEmpty,
    );
    await tester.enterText(field, '/game4');
    await tester.pumpAndSettle();
    expect(marked(), '/game4');
    // Typed to the end: Enter runs it at once.
    await press(LogicalKeyboardKey.enter);
    expect(core.calls, ['command games $_group game4 []']);
  });

  testWidgets('a dragged point follows the hand, the extension hears about it seldom', (tester) async {
    final core = FakeExtensions([fakeExtension(name: 'Pad')]);
    await open(tester, core, const ExtensionLayer());
    Future<void> put(double x) async {
      core.push('pad', 'window', {
        'title': 'Pad',
        'content': {
          'kind': 'pad',
          'aspect': 1.8,
          'value': {'x': x, 'y': 0.5},
          'onMove': {'call': 5},
        },
      });
      await tester.pump();
    }

    double at() => tester.widget<AppPad>(find.byType(AppPad)).value!.dx;
    await put(0.5);
    final box = tester.getRect(find.byType(AppPad));
    final hand = await tester.startGesture(box.center, kind: PointerDeviceKind.mouse);
    for (var i = 1; i <= 100; i++) {
      await hand.moveTo(box.center + Offset(box.width * 0.4 * i / 100, 0), timeStamp: Duration(milliseconds: i));
      await tester.pump(const Duration(milliseconds: 1));
      expect(at(), closeTo(0.5 + 0.4 * i / 100, 0.01), reason: 'right under the mouse');
    }
    expect(core.calls.length, inInclusiveRange(2, 5));
    // A late answer about an old place does not pull it back.
    await put(0.55);
    expect(at(), closeTo(0.9, 0.001));
    await tester.pump(const Duration(milliseconds: 100));
    expect(core.calls.last, startsWith('ui pad 5 [0.9'), reason: 'the last place is always told');
    await hand.up();
    await tester.pump(const Duration(seconds: 1));
    expect(at(), 0.55);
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
    expect(find.byType(ComposerHints), findsOneWidget);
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

  testWidgets('a look with a scene: it lies behind the window, the snow under the panels, nothing restarts', (
    tester,
  ) async {
    final core = FakeExtensions([fakeExtension(name: 'winter')]);
    final c = await pumpWithClient(
      tester,
      _client(),
      const _Counter(),
      overrides: [extensionsCoreProvider.overrideWithValue(core)],
      app: (screen) => AppRoot(
        home: Material(type: MaterialType.transparency, child: screen),
      ),
    );
    c.read(extensionsProvider.notifier).start('');
    await tester.pump(const Duration(seconds: 13));
    await tester.tap(find.text('0'));
    await tester.pump();
    final scene = find.byKey(const ValueKey('scene'));
    final snow = find.descendant(of: find.byType(ExtensionBackLayer), matching: find.byType(AppParticles));
    expect(scene, findsNothing);
    core
      ..push('winter', 'effect', {
        'emoji': ['❄'],
        'behind': true,
      })
      ..push('winter', 'look', {
        'base': 'light',
        'title_font': 'Forum',
        'scene': {
          'colors': ['#93A9DF'],
          'shapes': [
            for (final kind in ['ring', 'star', 'drift']) {'kind': kind, 'color': '#80FFFFFF'},
          ],
        },
      });
    await tester.pump();
    await tester.pump();
    expect(scene, findsOneWidget);
    expect(snow, findsOneWidget);
    expect(tester.element(find.text('1')).tokens.text.title.fontFamily, 'Forum');
    core.push('winter', 'look', null);
    await tester.pump();
    await tester.pump();
    expect(scene, findsNothing);
    expect(snow, findsNothing);
    expect(find.text('1'), findsOneWidget);
    core.push('winter', 'effect', null);
    await tester.pump();
  });

  testWidgets('after a failed start the page of an extension says why it does not work', (tester) async {
    final core = FakeExtensions([fakeExtension(name: 'Winter')])..heldNow = true;
    await open(tester, core, const SingleChildScrollView(child: ExtensionsPanel()));
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.byType(ExtensionPage), findsOneWidget);
    await tester.tap(find.text('Turn on again'));
    await tester.pumpAndSettle();
    expect(core.heldNow, isFalse);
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

  test('the guide knows every name', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final guide = await rootBundle.loadString(extensionGuide);
    final words = RegExp('`[^`\\n]+`').allMatches(guide).expand((m) => m[0]!.replaceAll('`', '').split(' ')).toSet();
    final names = [
      ...AppColors.names,
      ...[...appFonts, ...appTitleFonts].expand((f) => f.split(' ')),
      ...AppSound.values.map((s) => s.name),
      ...FeelFly.values.map((f) => f.name),
      ...AppFramePlace.values.map((p) => p.name),
    ];
    expect(names.where((n) => !words.contains(n)), isEmpty);
    expect(AppInfoPanel.icons.keys.where((n) => !guide.contains('$n,') && !guide.contains('$n or')), isEmpty);
  });

  test('the looks of the guide are applied', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final guide = await rootBundle.loadString(extensionGuide);
    final looks = [
      for (final m in RegExp(r'^app\.look\((\{.*?^\})\);', multiLine: true, dotAll: true).allMatches(guide))
        // From JavaScript to JSON.
        jsonDecode(
          m[1]!
              .replaceAll(RegExp(r'//.*'), '')
              .replaceAll("'", '"')
              .replaceAllMapped(RegExp(r'(\w+):'), (k) => '"${k[1]}":')
              .replaceAllMapped(RegExp(r',(\s*[}\]])'), (k) => k[1]!),
        ),
    ];
    expect(looks, hasLength(2));
    for (final json in looks) {
      final look = ExtensionLook.parse(json)!;
      final base = tokensFor(look.base!);
      final next = look.theme.applyAsLook(base, decor: look.decor);
      expect(next, isNot(same(base)), reason: '$json');
      final names = (json as Map<String, dynamic>)['colors'] as Map<String, dynamic>;
      expect(look.theme.colors.keys, names.keys);
      final c = next.colors;
      for (final under in look.decor.scene?.colors ?? [c.background]) {
        for (final ground in [c.background, c.surface, c.window, c.sidebar, c.header, c.composer, c.panel]) {
          expect(contrastOf(c.text, Color.alphaBlend(ground, under)), greaterThan(4.5));
        }
        expect(contrastOf(c.textMuted, Color.alphaBlend(c.sidebar, under)), greaterThan(3));
      }
      expect(contrastOf(c.bubbleTextMine, c.bubbleMine), greaterThan(4.5));
    }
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

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _n = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(onTap: () => setState(() => _n++), child: Text('$_n'));
}
