import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/ui/kit/kit.dart';

import 'support/fake_client.dart';

const _room = '!d@example.org';

FakeClient _client({int unread = 0, int count = 3, String? peer}) => FakeClient()
  ..roomList = [
    RoomItem(
      canInvite: true,
      canCreateChannels: true,
      proposals: 0,
      roomId: _room,
      kind: peer == null ? RoomKind.group : RoomKind.dm,
      peer: peer,
      title: 'Friends',
      memberCount: 3,
      unread: unread,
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
    ),
  ]
  ..timelines = {
    _room: [for (var i = 1; i <= count; i++) message('\$$i', 'anna@example.org', 'message $i', seq: i)],
  };

void main() {
  testWidgets('pinned: the bar, jumping to a message, the list, pinning from the menu', (tester) async {
    final client = _client(count: 80);
    final items = client.timelines[_room]!;
    client.pinned[_room] = [items[2], items[40]];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    expect(find.text('Pinned 1 of 2'), findsOneWidget);
    expect(find.text('message 3', findRichText: true), findsOneWidget, reason: 'only in the bar so far');
    await tester.tap(find.byType(AppPinBar));
    await tester.pumpAndSettle();
    expect(find.text('message 3', findRichText: true), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppFlash), matching: find.text('message 3', findRichText: true)),
      findsOneWidget,
    );
    expect(find.text('Pinned 2 of 2'), findsOneWidget);

    await tester.tap(find.byTooltip('All pinned'));
    await tester.pumpAndSettle();
    expect(find.text('Pinned messages'), findsOneWidget);
    await tester.tap(find.byTooltip('Unpin').first);
    await tester.pumpAndSettle();
    expect(client.calls, contains('pin $_room \$3 false'));
    client.pinned[_room] = [];
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.pins, roomId: _room, users: []));
    await tester.pumpAndSettle();
    expect(find.text('No pinned messages.'), findsOneWidget);
    expect(find.byType(AppPinBar), findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle(const Duration(seconds: 5));

    await tester.tap(find.text('message 3', findRichText: true), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pin'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('pin $_room \$3 true'));
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('"read silently": the receipt goes only when allowed', (tester) async {
    final client = _client(unread: 3);
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read quietly'));
    await tester.pumpAndSettle();
    expect(find.text('message 3', findRichText: true), findsOneWidget);
    expect(client.calls.where((c) => c.startsWith('read')), isEmpty);

    await tester.tap(find.text('Quietly'));
    await tester.pumpAndSettle();
    expect(find.text('Quietly'), findsNothing);
    expect(client.calls, contains(r'read $3'));
  });

  testWidgets('a person is blocked from the menu of their chat', (tester) async {
    final client = _client(peer: 'anna@example.org');
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(client.calls, isNot(contains('block anna@example.org true')), reason: 'a question first');
    await tester.tap(find.text('Block').last);
    await tester.pumpAndSettle();
    expect(client.calls, contains('block anna@example.org true'));
  });
}
