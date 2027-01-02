import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/app/shell/sidebar.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/chats/state/chat_search.dart';
import 'package:koksha/features/chats/ui/chat_search.dart';
import 'package:koksha/features/chats/ui/shared_media.dart';
import 'package:koksha/features/contacts/ui/address_text.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

const _room = '!d@example.org';

RoomItem _item(RoomKind kind, String title) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: _room,
  kind: kind,
  title: title,
  memberCount: 3,
  unread: 0,
  myRole: Role.owner,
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

/// Four hundred messages of Anna and Boris; the words are in three of them.
FakeClient _client({RoomKind kind = RoomKind.group, String title = 'Friends'}) => FakeClient()
  ..roomList = [_item(kind, title)]
  ..memberList = [_member('anna'), _member('boris')]
  ..timelines = {
    _room: [
      for (var i = 1; i <= 400; i++)
        message(
          '\$$i',
          i.isEven ? 'anna@example.org' : 'boris@example.org',
          i == 5 || i == 200 || i == 399 ? 'The Party number $i' : 'message $i',
          seq: i,
        ),
    ],
  };

MemberItem _member(String name) => MemberItem(
  address: '$name@example.org',
  displayName: name,
  role: Role.member,
  active: true,
  canInvite: false,
  canCreateChannels: false,
);

void main() {
  testWidgets('search in a chat: words, a far result, the sender, closing', (tester) async {
    final client = _client();
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Search in this chat'));
    await tester.pumpAndSettle();
    final field = find.descendant(of: find.byType(ChatSearchBar), matching: find.byType(EditableText));
    await tester.enterText(field, 'party');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final hits = find.byType(AppSearchHit);
    expect(hits, findsNWidgets(3));
    expect(client.calls.where((c) => c.startsWith('search')), ['search party|||'], reason: 'one query after typing');

    // The oldest one is hundreds of rows away.
    await tester.tap(hits.last);
    await tester.pumpAndSettle();
    expect(hits, findsNothing, reason: 'the list gives way to the chat');
    expect(
      find.descendant(of: find.byType(AppFlash), matching: find.text('The Party number 5', findRichText: true)),
      findsOneWidget,
    );
    expect(find.text('3 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Newer result'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.text('The Party number 200', findRichText: true), findsOneWidget);

    await tester.tap(find.byTooltip('Whose messages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('boris').last);
    await tester.pumpAndSettle();
    expect(client.calls.last, 'search party|boris@example.org||');
    expect(hits, findsNWidgets(2));
    expect(find.text('From: boris'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Newer result'), findsNothing);
    expect(hits, findsNothing);
  });

  testWidgets('Ctrl+F in any layout; days: one or a span; any date again', (tester) async {
    final client = _client(kind: RoomKind.saved, title: '');
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Saved messages'));
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    // The key "F" gives "а" in the Russian layout.
    const russian = KeyDownEvent(
      physicalKey: PhysicalKeyboardKey.keyF,
      logicalKey: LogicalKeyboardKey(0x430),
      timeStamp: Duration.zero,
    );
    expect(searchAction.shortcut!.accepts(russian, HardwareKeyboard.instance), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Older result'), findsOneWidget);
    expect(find.byTooltip('Whose messages'), findsNothing, reason: 'everything there is mine');

    expect(find.byType(AppModeChip), findsNothing, reason: 'only a calendar inside the field');
    await tester.tap(find.byTooltip('Messages of which days').last);
    await tester.pumpAndSettle();
    final today = DateTime.now();
    await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.byTooltip('Previous month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20'));
    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    int at(int day) => DateTime(today.year, today.month - 1, day).millisecondsSinceEpoch;
    expect(client.calls.last, 'search ||${at(12)}|${at(21)}');

    await tester.tap(find.byType(AppModeChip));
    await tester.pumpAndSettle();
    expect(find.byType(AppModeChip), findsNothing, reason: 'any date again');
    expect(find.byType(AppSearchHit), findsNothing);
  });

  testWidgets('messages of all chats: by words and by a day; a press shows the message', (tester) async {
    final client = _client();
    await pumpWithClient(tester, client, const HomeScreen());
    final field = find.descendant(of: find.byType(Sidebar), matching: find.byType(EditableText));
    await tester.enterText(field, 'party number');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('MESSAGES'), findsOneWidget);
    expect(client.calls.where((c) => c.startsWith('everywhere')), ['everywhere party number||']);
    final hits = find.byType(AppSearchHit);
    expect(hits, findsNWidgets(3));
    await tester.tap(hits.last);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppFlash), matching: find.text('The Party number 5', findRichText: true)),
      findsOneWidget,
    );

    await tester.enterText(field, '');
    await tester.pumpAndSettle();
    expect(hits, findsNothing);
    await tester.tap(find.descendant(of: find.byType(Sidebar), matching: find.byTooltip('Messages of which days')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.byTooltip('Previous month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    final today = DateTime.now();
    int at(int day) => DateTime(today.year, today.month - 1, day).millisecondsSinceEpoch;
    expect(client.calls.last, 'everywhere |${at(12)}|${at(13)}');
    await tester.tap(find.byType(AppModeChip));
    await tester.pumpAndSettle();
    expect(find.byType(AppModeChip), findsNothing);
  });

  testWidgets('where and from whom: chips, only messages, one chat with its whole history', (tester) async {
    final client = _client();
    await pumpWithClient(tester, client, const HomeScreen());
    final side = find.byType(Sidebar);
    Future<void> settle() async {
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    Future<void> choose({String? tab, required String what}) async {
      await tester.tap(find.descendant(of: side, matching: find.byTooltip('Where and whose messages')));
      await tester.pumpAndSettle();
      if (tab != null) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.text(what)).last);
      await settle();
    }

    await choose(what: 'Groups');
    expect(client.calls.last, startsWith('everywhere'));
    expect(find.widgetWithText(AppModeChip, 'Groups'), findsOneWidget);
    await choose(tab: 'From whom', what: 'Me');
    expect(find.widgetWithText(AppModeChip, 'From: Me'), findsOneWidget);
    expect(find.text('CHATS'), findsNothing);
    await tester.tap(find.widgetWithText(AppModeChip, 'From: Me'));
    await settle();
    final name = client.roomList.firstWhere((r) => r.kind == RoomKind.group).title;
    await choose(what: name);
    expect(client.calls.last, startsWith('search '));
    await tester.tap(find.byType(AppModeChip));
    await settle();
    expect(find.byType(AppModeChip), findsNothing);
  });

  testWidgets('long lists: the next page comes at the end of the list', (tester) async {
    final client = _client()..searchPage = 30;
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search in this chat'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.byType(ChatSearchBar), matching: find.byType(EditableText)),
      'mess',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('30+'), findsOneWidget);
    final list = find.descendant(of: find.byType(ChatSearchResults), matching: find.byType(ListView));
    await tester.fling(list, const Offset(0, -3000), 5000);
    await tester.pumpAndSettle();
    expect(find.text('30+'), findsNothing);
  });

  testWidgets('the title of "Saved messages" opens media, files and links', (tester) async {
    final client = _client(kind: RoomKind.saved, title: '');
    client.timelines[_room] = [message(r'$1', 'me@example.org', 'see https://koksha.example/x', mine: true)];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Saved messages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved messages').last);
    await tester.pumpAndSettle();
    expect(find.byType(SharedMedia), findsOneWidget);
    await tester.tap(find.text('Links'));
    await tester.pumpAndSettle();
    expect(find.text('https://koksha.example/x'), findsOneWidget);
  });

  testWidgets('name and address: one press copies, the address says so', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await pumpWithClient(
      tester,
      FakeClient(),
      const Center(child: AddressText('anna@example.org', name: AppText.heading('Anna'))),
    );
    expect(find.byType(Tooltip), findsNothing);
    await tester.tap(find.text('Anna'));
    await tester.pump();
    await tester.pump();
    expect(copied, 'anna@example.org');
    expect(find.text('Address copied'), findsOneWidget);
    expect(find.text('anna@example.org'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('anna@example.org'), findsOneWidget);
  });

  test('marked words: any case, a long beginning is cut off', () {
    final parts = markedParts('Ёлка стоит', ['елка']);
    expect(parts.first, (text: 'Ёлка', marked: true));
    final long = markedParts('${'word ' * 30}target end', ['TARGET']);
    expect(long.first.text, '…');
    expect(long.where((p) => p.marked).single.text, 'target');
    expect(long.map((p) => p.text).join().length, lessThan(70));
  });
}
