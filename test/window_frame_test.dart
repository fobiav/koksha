import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_root.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/desktop/compact.dart';
import 'package:koksha/core/desktop/desktop.dart';
import 'package:koksha/core/extensions/extensions.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:koksha/features/calls/ui/call_panel.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_engine.dart';
import 'support/fake_extensions.dart';
import 'support/fake_windows.dart';

class _Frame extends ChangeNotifier implements WindowFrame {
  final log = <String>[];

  @override
  bool get main => true;
  @override
  bool maximized = false;
  @override
  void minimize() => log.add('minimize');
  @override
  void toggleMaximize() {
    maximized = !maximized;
    notifyListeners();
  }

  @override
  void close() => log.add('close');
  @override
  Widget dragArea(Widget child) => child;
  @override
  Widget maximizeArea(Widget child) => child;
  bool over = false;
  @override
  bool overMaximize() => over;
}

RoomItem _room(String id, String title) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: RoomKind.dm,
  title: title,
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
);

void main() {
  testWidgets('the switch of an extension: the name in capitals, the colour, pausing', (tester) async {
    final frame = _Frame();
    ExtensionItem rage({(String, String)? words}) => fakeExtension(
      name: 'RageMode',
      paused: true,
      toggle: ExtensionSwitch(on_: '🤬', off: '🙂', color: '#e5352b', caps: true, words: words),
    );
    final core = FakeExtensions([rage()]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [extensionsCoreProvider.overrideWithValue(core), desktopShellProvider.overrideWithValue(null)],
        child: AppRoot(frame: frame, home: const SizedBox.expand()),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(AppTitleBar)));
    container.read(extensionsProvider.notifier).start('');
    await tester.pumpAndSettle();
    expect(find.text('Koksha'), findsOneWidget);
    final close = tester.getRect(find.byIcon(AppIcons.close));
    expect(close.right, greaterThan(780), reason: 'the buttons stay at the edge');
    final face = tester.getCenter(find.text('🙂'));
    final mark = tester.getRect(find.byType(AppMark));
    expect(mark.center.dy, closeTo(AppTitleBar.height / 2, 1));
    await tester.tap(find.text('🙂'));
    await tester.pumpAndSettle();
    expect(core.calls, contains('pause ragemode false'));

    bool seen(String text) =>
        tester.widget<Visibility>(find.ancestor(of: find.text(text), matching: find.byType(Visibility)).first).visible;
    expect((seen('KOKSHA'), seen('Koksha')), (true, false));
    expect(tester.getRect(find.byIcon(AppIcons.close)), close);
    expect(tester.getCenter(find.text('🤬')), face, reason: 'nothing moves');
    expect(tester.getRect(find.byType(AppMark)), mark);
    await tester.tap(find.text('🤬'));
    await tester.pumpAndSettle();
    expect((seen('KOKSHA'), seen('Koksha')), (false, true));

    core.items = [rage(words: ('Usual', 'RAGE'))];
    container.read(extensionsProvider.notifier).read();
    await tester.pumpAndSettle();
    expect(find.text('🙂'), findsNothing);
    await tester.tap(find.text('RAGE'));
    expect(core.calls.last, 'pause ragemode false');

    container.read(extensionsProvider.notifier).enable('ragemode', on: false);
    await tester.pumpAndSettle();
    expect(find.text('RAGE'), findsNothing);
    await tester.pump(const Duration(seconds: 40));
  });

  testWidgets('more than six switches: the rest is behind "…", a hidden one is not there', (tester) async {
    final core = FakeExtensions([
      for (var i = 1; i <= 9; i++)
        fakeExtension(
          name: 'Ext$i',
          toggle: ExtensionSwitch(on_: '$i', off: '$i', caps: false),
          toggleShown: i != 2,
        ),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [extensionsCoreProvider.overrideWithValue(core), desktopShellProvider.overrideWithValue(null)],
        child: AppRoot(frame: _Frame(), home: const SizedBox.expand()),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(AppTitleBar)));
    container.read(extensionsProvider.notifier).start('');
    await tester.pumpAndSettle();
    expect(find.byType(AppSwitchChip), findsNWidgets(6));
    expect(find.text('2'), findsNothing);
    await tester.tap(find.byIcon(AppIcons.more));
    await tester.pumpAndSettle();
    expect(find.text('On'), findsNWidgets(2));
    await tester.tap(find.text('9 Ext9'));
    await tester.pumpAndSettle();
    expect(core.calls.last, 'pause ext9 true');
    await tester.pump(const Duration(seconds: 40));
  });

  testWidgets('own title bar: buttons work, the menu opens under the mouse', (tester) async {
    final frame = _Frame();
    late BuildContext inner;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [desktopShellProvider.overrideWithValue(null)],
        child: AppRoot(
          frame: frame,
          home: Builder(
            builder: (context) {
              inner = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    expect(MediaQuery.sizeOf(inner).height, 600 - AppTitleBar.height);
    // In the middle of the bar, one pixel of which is its lower edge.
    expect(tester.getCenter(find.byType(AppMark)).dy, closeTo(AppTitleBar.height / 2, 1));
    await tester.tap(find.byIcon(AppIcons.windowMinimize));
    await tester.tap(find.byIcon(AppIcons.close));
    expect(frame.log, ['minimize', 'close']);
    await tester.tap(find.byIcon(AppIcons.windowMaximize));
    await tester.pump();
    expect(find.byIcon(AppIcons.windowRestore), findsOneWidget);

    showAppMenu<int>(inner, const Offset(100, 200), const [AppMenuItem(1, 'Item')]).ignore();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Item')).dy, closeTo(215, 15));
    // The window is grabbed by the title: the menu closes, a dialog would stay.
    await tester.tapAt(const Offset(300, 10));
    await tester.pumpAndSettle();
    expect(find.text('Item'), findsNothing);

    // Windows reports that the mouse left "maximise" while it is still there.
    Color? fill() => tester
        .widget<Container>(
          find.ancestor(of: find.byIcon(AppIcons.windowRestore), matching: find.byType(Container)).first,
        )
        .color;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(300, 300));
    await mouse.moveTo(tester.getCenter(find.byIcon(AppIcons.windowRestore)));
    await tester.pump();
    expect(fill(), isNotNull);
    frame.over = true;
    await mouse.moveTo(const Offset(300, 300));
    await tester.pump(const Duration(milliseconds: 200));
    expect(fill(), isNotNull);
    frame.over = false;
    await tester.pump(const Duration(milliseconds: 100));
    expect(fill(), isNull);
    await mouse.removePointer();
  });

  testWidgets('the compact mode: the bar, what is remembered', (tester) async {
    final window = FakeShaper();
    final saved = MemorySettingsBackend({'layout.window': '1400 900', 'layout.compact_window': '400 700'});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [windowShaperProvider.overrideWithValue(window), settingsBackendProvider.overrideWithValue(saved)],
        child: AppRoot(frame: _Frame(), home: const SizedBox.expand()),
      ),
    );
    await tester.pumpAndSettle();
    expect(window.sizes, {WindowShape.full: const Size(1400, 900), WindowShape.compact: const Size(400, 700)});
    expect(window.log, [(WindowShape.full, false)]);
    expect(find.byIcon(AppIcons.pin), findsNothing);

    await tester.tap(find.byIcon(AppIcons.compact));
    await tester.pumpAndSettle();
    expect(window.log.last, (WindowShape.compact, false));
    expect(find.byIcon(AppIcons.windowMaximize), findsNothing);
    await tester.tap(find.byIcon(AppIcons.pin));
    await tester.pumpAndSettle();
    expect(window.log.last, (WindowShape.compact, true));
    expect((saved.values['layout.compact'], saved.values['layout.compact_on_top']), ('1', '1'));

    // Made larger by the person; while it is maximized or hidden there is nothing to remember.
    window.plain = (WindowShape.compact, const Size(420, 650));
    tester.view.physicalSize = const Size(900, 700);
    addTearDown(tester.view.reset);
    await tester.pump(const Duration(seconds: 1));
    expect(saved.values['layout.compact_window'], '420 650');
    window.plain = null;
    tester.view.physicalSize = const Size(950, 700);
    await tester.pump(const Duration(seconds: 1));
    expect(saved.values['layout.compact_window'], '420 650');

    await tester.tap(find.byIcon(AppIcons.compactExit));
    await tester.pumpAndSettle();
    expect(window.log.last, (WindowShape.full, false), reason: 'only the compact one stays on top');
  });

  testWidgets('the compact mode in a call: either the call or a chat with the call in a line', (tester) async {
    final client = FakeClient()
      ..roomList = [_room('!a', 'Anna'), _room('!b', 'Bob')]
      ..onJoin = ((room) => JoinedCall(
        call: CallInfo(roomId: room, callId: 'c', startedBy: '@me', startedAt: 1, members: const []),
        url: '',
        livekitRoom: '',
        token: '',
        identity: 'me|A',
      ));
    final c = await pumpWithClient(
      tester,
      client,
      const AppShell(),
      session: fakeSession,
      engine: FakeEngine(),
      overrides: [windowShaperProvider.overrideWithValue(FakeShaper())],
    );
    c.read(compactProvider.notifier).set(true);
    tester.view.physicalSize = WindowShape.compact.size;
    await tester.pumpAndSettle();
    expect(find.byType(AppCallStrip), findsNothing);
    await c.read(activeCallProvider.notifier).join('!a');
    await tester.pumpAndSettle();
    expect(find.byType(AppCallStrip), findsOneWidget, reason: 'under the list');
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
    expect(find.byType(AppCallStrip), findsOneWidget, reason: 'under another chat');

    await tester.tap(find.byTooltip('Open the call'));
    await tester.pumpAndSettle();
    expect(find.byType(AppCallStrip), findsNothing);
    expect(find.byType(CallPanel), findsOneWidget);
    expect(c.read(chatCoveredProvider('!a')), isTrue);

    await tester.tap(find.byIcon(AppIcons.chat));
    await tester.pumpAndSettle();
    expect(find.byType(CallPanel), findsNothing);
    expect(find.byType(AppCallStrip), findsOneWidget);
    expect(c.read(chatCoveredProvider('!a')), isFalse);

    await tester.tap(find.descendant(of: find.byType(AppCallStrip), matching: find.byIcon(AppIcons.callEnd)));
    await tester.pumpAndSettle();
    expect(find.byType(AppCallStrip), findsNothing);
    expect(c.read(activeCallProvider), isNull);
  });
}
