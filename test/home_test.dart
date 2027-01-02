import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/app/navigation.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/app/shell/sidebar.dart';
import 'package:koksha/core/format.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/features/chats/ui/room_list.dart';
import 'package:koksha/features/chats/ui/texts.dart';
import 'package:koksha/features/contacts/ui/address_text.dart';
import 'package:koksha/features/contacts/ui/status_menu.dart';
import 'package:koksha/l10n/l10n.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

RoomItem _dm(String id, String title, {int unread = 0}) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: RoomKind.dm,
  title: title,
  peer: '$title@example.org',
  memberCount: 2,
  unread: unread,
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
  testWidgets('search filters chats, the ☰ menu and night mode', (tester) async {
    final client = FakeClient()..roomList = [_dm('!a', 'Anna'), _dm('!b', 'Boris')];
    final c = await pumpWithClient(tester, client, const HomeScreen(), session: fakeSession);
    await tester.enterText(find.byType(TextField).first, 'bor');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Boris'), findsOneWidget);
    expect(find.text('Anna'), findsNothing);
    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Anna'), findsOneWidget);

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Create a group'), findsOneWidget);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await tester.tap(find.byType(AddressText));
    await tester.pump();
    expect(copied, fakeSession.address);
    expect(find.text('Address copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.bySemanticsLabel(RegExp('Profile photo')));
    await tester.pumpAndSettle();
    expect(find.text('Upload photo'), findsOneWidget);
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Night mode'));
    await tester.pumpAndSettle();
    expect(c.read(settingsProvider.notifier).valueOf(themeSetting), AppThemeId.light);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(c.read(navigationProvider), AppSection.settings);
  });

  testWidgets('the list of chats keeps its smallest width and folds at the very edge', (tester) async {
    final client = FakeClient()..roomList = [_dm('!a', 'Anna', unread: 3), _dm('!b', 'Boris')];
    final c = await pumpWithClient(tester, client, const HomeScreen(), session: fakeSession);
    final edge = find.byKey(const ValueKey('sidebar edge'));
    double width() => tester.getSize(find.byType(Sidebar)).width;
    expect(width(), 340);

    final mouse = await tester.startGesture(tester.getCenter(edge), kind: PointerDeviceKind.mouse);
    Future<void> to(double x) async {
      await mouse.moveTo(Offset(x, 300));
      await tester.pumpAndSettle();
    }

    await to(200);
    expect(width(), sidebarMinWidth);
    await to(130);
    expect(width(), sidebarMinWidth, reason: 'not at the edge yet');
    await to(100);
    expect(width(), 84);
    await to(150);
    expect(width(), sidebarMinWidth, reason: 'the same drag brings it back');
    await to(30);
    await mouse.up();
    await tester.pumpAndSettle();
    expect(width(), 84);
    expect(find.text('Anna'), findsNothing);
    expect(find.text('3'), findsWidgets);
    expect(c.read(settingsBackendProvider).load()['layout.sidebar_folded'], '1');

    // A chat opens by its avatar, the tabs are icons.
    await tester.tap(find.byType(RoomRow).last);
    await tester.pumpAndSettle();
    expect(c.read(selectedRoomProvider), '!b');
    expect(width(), 84);

    // The search unfolds the panel and folds it back.
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(width(), sidebarMinWidth);
    await tester.enterText(find.byType(TextField).first, 'ann');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(RoomRow), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(width(), 84);

    await tester.drag(edge, const Offset(250, 0));
    await tester.pumpAndSettle();
    expect(width(), 334);
    expect(find.text('Anna'), findsOneWidget);
    expect(c.read(settingsBackendProvider).load()['layout.sidebar_folded'], '0');
  });

  testWidgets('a section over the chat closes with the cross, the tab stays', (tester) async {
    final c = await pumpWithClient(tester, FakeClient(), const AppShell());
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    c.read(navigationProvider.notifier).open(AppSection.contacts);
    await tester.pumpAndSettle();
    expect(find.byType(AppWindowPanel), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(AppWindowPanel), findsNothing);
    expect(c.read(navigationProvider), AppSection.spaces);
  });

  testWidgets('timeline: days, new messages, groups, a link', (tester) async {
    final client = FakeClient()
      ..roomList = [_dm('!a', 'Anna', unread: 1)]
      ..timelines = {
        '!a': [
          message('1', 'Anna@example.org', 'first', seq: 1),
          message('2', 'Anna@example.org', 'second', seq: 2),
          message('3', 'Anna@example.org', 'see https://example.com.', seq: 3),
        ],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    expect(find.text('New messages'), findsOneWidget);
    final rows = tester.widgetList<AppMessageRow>(find.byType(AppMessageRow)).toList();
    expect([for (final r in rows) (r.first, r.last)], unorderedEquals([(true, false), (false, true), (true, true)]));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a status is chosen for a time in a menu beside', (tester) async {
    final client = FakeClient()..roomList = [_dm('!a', 'Anna')];
    await pumpWithClient(tester, client, const HomeScreen(), session: fakeSession);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppStateButton));
    await tester.pumpAndSettle();
    expect(find.text('You get no notifications'), findsOneWidget);
    final menu = find.ancestor(
      of: find.text('You get no notifications'),
      matching: find.byWidgetPredicate((w) => w is Material && w.elevation > 0),
    );
    expect(tester.getRect(menu).right, appSideMenuWidth - tester.getRect(menu).left, reason: 'inside the side menu');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Do not disturb')));
    await tester.pumpAndSettle();
    final row = tester.getRect(find.text('Do not disturb')), hour = tester.getRect(find.text('For 1 hour'));
    expect(hour.left, greaterThan(row.right));
    // Along the rows: the menu of the one under the mouse takes the place of the other at once.
    for (final other in ['Invisible', 'Do not disturb', 'Busy', 'Do not disturb']) {
      await mouse.moveTo(tester.getCenter(find.text(other)));
      await tester.pump();
      expect(find.text('For 1 hour'), findsOneWidget, reason: other);
      expect(
        tester.getRect(find.text('For 15 minutes')).top,
        closeTo(tester.getRect(find.text(other)).top, 24),
        reason: other,
      );
    }
    // Towards the open menu over a corner of the next row: the menu stays.
    final open = tester.getTopLeft(find.text('For 1 hour')), from = tester.getCenter(find.text('Do not disturb'));
    final next = tester.getCenter(find.text('Invisible')).dy;
    await mouse.moveTo(Offset(open.dx - 24, next));
    await tester.pump();
    expect(tester.getTopLeft(find.text('For 1 hour')), open);
    // It stopped there: now the row is meant.
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(find.text('For 1 hour')).dy, greaterThan(open.dy));
    await mouse.moveTo(from);
    await tester.pump();
    expect(find.text('For 1 hour'), findsOneWidget);
    // Straight into the menu.
    await mouse.moveTo(Offset(hour.left, tester.getCenter(find.text('For 15 minutes')).dy));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('For 1 hour'));
    await tester.pumpAndSettle();
    final p = client.privacySettings;
    expect(p.status, UserStatus.dnd);
    final left = p.statusUntil! - DateTime.now().millisecondsSinceEpoch;
    expect(left, inInclusiveRange(59 * 60 * 1000, 60 * 60 * 1000));

    // A press on the status itself: until it is changed.
    await tester.tap(find.byType(AppStateButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('Until '), findsOneWidget);
    await tester.tap(find.text('Invisible'));
    await tester.pumpAndSettle();
    expect((client.privacySettings.status, client.privacySettings.statusUntil), (UserStatus.invisible, null));
  });

  testWidgets('on a phone a status is chosen on a sheet, its time is the next page', (tester) async {
    debugPhoneOverride = true;
    addTearDown(() => debugPhoneOverride = null);
    final client = FakeClient();
    await pumpWithClient(
      tester,
      client,
      Consumer(
        builder: (context, ref, _) =>
            AppButton(label: 'Status', onPressed: () => pickStatus(context, ref, Offset.zero)),
      ),
      session: fakeSession,
    );
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Busy'));
    await tester.pumpAndSettle();
    expect(find.text('Others see that you are busy'), findsNothing);
    final row = tester.getRect(find.ancestor(of: find.text('For 3 days'), matching: find.byType(AppLitRow)));
    expect(row.height, greaterThanOrEqualTo(56));
    expect(tester.getRect(find.text('Forever')).bottom, greaterThan(700), reason: 'at the bottom of the screen');
    // Back is to the first page.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Busy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forever'));
    await tester.pumpAndSettle();
    expect((client.privacySettings.status, client.privacySettings.statusUntil), (UserStatus.busy, null));
    expect(find.text('For 3 days'), findsNothing);
  });

  testWidgets('the reaction at the corner: after a moment on a message, opens upwards', (tester) async {
    final client = FakeClient()
      ..roomList = [_dm('!a', 'Anna')]
      ..timelines = {
        '!a': [for (var i = 1; i <= 3; i++) message('$i', 'Anna@example.org', 'message number $i', seq: i)],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    final button = find.byType(AppReactionButton);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    // The mouse passes over the messages: nothing appears.
    for (var i = 1; i <= 3; i++) {
      await mouse.moveTo(tester.getCenter(find.text('message number $i', findRichText: true)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(button, findsNothing);
    }
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
    final bubble = tester.getRect(
      find.ancestor(of: find.text('message number 3', findRichText: true), matching: find.byType(AppBubble)),
    );
    final small = tester.getRect(button);
    expect(small.center.dx, closeTo(bubble.right + 10, 0.1));
    expect(small.bottom, closeTo(bubble.bottom + 3, 0.1));

    await mouse.moveTo(small.center);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.descendant(of: button, matching: find.text('🔥')), findsOneWidget);
    final open = tester.getRect(button);
    expect(open.bottom, closeTo(small.bottom, 0.1), reason: 'it grows upwards');
    expect(open.height, greaterThan(100));
    await mouse.down(small.center);
    await mouse.up();
    await tester.pumpAndSettle();
    expect(client.calls, contains('react 3 ❤️'));

    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(button, findsNothing);
  });

  testWidgets('the reaction at the corner goes at once when the chat is scrolled', (tester) async {
    final client = FakeClient()
      ..roomList = [_dm('!a', 'Anna')]
      ..timelines = {
        '!a': [for (var i = 1; i <= 40; i++) message('$i', 'Anna@example.org', 'message number $i', seq: i)],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    final list = tester.getRect(find.ancestor(of: find.byType(AppMessageRow), matching: find.byType(Scrollable)).first);
    final button = find.byType(AppReactionButton);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    final at = tester.getCenter(find.text('message number 38', findRichText: true));
    Future<void> wait() async {
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
    }

    await mouse.moveTo(at);
    await wait();
    expect(button, findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.sendEventToBinding(PointerScrollEvent(position: at, scrollDelta: const Offset(0, -57)));
      await tester.pump();
      expect(button, findsNothing);
      await wait();
      expect(button, findsNothing, reason: 'the mouse itself has not moved');
    }
    await mouse.moveTo(at + const Offset(2, 0));
    await wait();
    expect(button, findsOneWidget);
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(list.bottom + 0.1));
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
  });

  testWidgets('the open reactions stand still under the mouse', (tester) async {
    final client = FakeClient()
      ..roomList = [_dm('!a', 'Anna')]
      ..timelines = {
        '!a': [for (var i = 1; i <= 3; i++) message('$i', 'Anna@example.org', 'message number $i', seq: i)],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    // The scale of the screen of a laptop: most places are between its pixels. The window is low,
    // so not all reactions fit.
    tester.view.devicePixelRatio = 1.25;
    tester.view.physicalSize = const Size(1251, 460);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    final button = find.byType(AppReactionButton);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('message number 3', findRichText: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    await mouse.moveTo(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    Rect of(String emoji) => tester.getRect(find.descendant(of: button, matching: find.text(emoji)));
    final before = (of('❤️'), of('👍'));
    await mouse.moveTo(before.$2.center);
    await tester.pumpAndSettle();
    expect((of('❤️'), of('👍')), before);
    expect(find.descendant(of: button, matching: find.byType(Scrollbar)), findsNothing);
    expect(find.descendant(of: button, matching: find.byType(RawScrollbar)), findsNothing);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
  });

  testWidgets('the reaction of a message at the top of the chat opens down', (tester) async {
    final client = FakeClient()
      ..roomList = [_dm('!a', 'Anna')]
      ..timelines = {
        '!a': [for (var i = 1; i <= 40; i++) message('$i', 'Anna@example.org', 'message number $i', seq: i)],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    // The highest message that is seen whole.
    final list = tester.getRect(find.ancestor(of: find.byType(AppMessageRow), matching: find.byType(Scrollable)).first);
    final top = tester
        .widgetList<AppBubble>(find.byType(AppBubble))
        .map((w) => tester.getRect(find.byWidget(w)))
        .where((r) => r.top >= list.top)
        .reduce((a, b) => a.top < b.top ? a : b);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(top.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    final button = find.byType(AppReactionButton);
    final small = tester.getRect(button);
    expect(small.bottom, closeTo(top.bottom + 3, 0.1), reason: 'closed, it is where it always is');
    await mouse.moveTo(small.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    final open = tester.getRect(button);
    expect(open.top, closeTo(small.top, 0.1), reason: 'it grows down');
    expect(open.height, closeTo(AppReactionButton.sizeOf(6).height, 6), reason: 'nothing is cut');
    await mouse.down(small.center);
    await mouse.up();
    await tester.pumpAndSettle();
    expect(client.calls.where((c) => c.startsWith('react') && c.endsWith('❤️')), hasLength(1));
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
  });

  test('links in text', () {
    expect(splitLinks('no links'), [('no links', false)]);
    expect(splitLinks('see https://a.b/c.'), [('see ', false), ('https://a.b/c', true), ('.', false)]);
  });

  test('day in the timeline', () async {
    final l = await L10n.delegate.load(const Locale('en'));
    final now = DateTime(2026, 12, 23, 0, 30);
    int at(int y, int m, int d) => DateTime(y, m, d, 23, 50).millisecondsSinceEpoch;
    expect(formatDay(now.millisecondsSinceEpoch, l, now: now), 'Today');
    expect(formatDay(at(2026, 12, 22), l, now: now), 'Yesterday');
    expect(formatDay(at(2026, 4, 17), l, now: now), '17 April');
    expect(formatDay(at(2025, 4, 17), l, now: now), '17 April 2025');
  });
}
