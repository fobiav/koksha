import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/format.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/l10n/l10n_en.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart' show Builder, Dialog, EditableText;

import 'support/fake_client.dart';

const _dm = '!d@example.org';
const _peer = 'anna@example.org';

FakeClient _client() => FakeClient()
  ..roomList = [
    const RoomItem(
      canInvite: true,
      canCreateChannels: true,
      proposals: 0,
      roomId: _dm,
      kind: RoomKind.dm,
      title: 'Anna',
      peer: _peer,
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
  ];

Future<void> _openChat(WidgetTester tester, FakeClient client) async {
  await pumpWithClient(tester, client, const HomeScreen());
  await tester.tap(find.text('Anna'));
  await tester.pumpAndSettle();
}

Future<void> _sendMenu(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(AppTextField).last, text);
  await tester.pump();
  final send = find.byWidgetPredicate((w) => w is AppIconButton && w.icon == AppIcons.send);
  await tester.tap(send, buttons: kSecondaryButton);
  await tester.pumpAndSettle();
}

void main() {
  final l = L10nEn();

  test('durations and time of a scheduled one', () {
    expect(formatTtl(10, l), '10 s');
    expect(formatTtl(300, l), '5 min');
    expect(formatTtl(3600, l), '1 h');
    expect(formatTtl(86399, l), '23:59:59');
    expect(formatCountdown(9001), '0:10');
    final now = DateTime(2026, 12, 20, 15);
    expect(formatWhen(DateTime(2026, 12, 20, 20).millisecondsSinceEpoch, l, now: now), '20:00');
    expect(formatWhen(DateTime(2026, 12, 21, 9).millisecondsSinceEpoch, l, now: now), '21 Dec at 09:00');
  });

  testWidgets('silent and disappearing: from the menu of the "Send" button', (tester) async {
    final client = _client();
    await _openChat(tester, client);

    await _sendMenu(tester, 'quiet');
    await tester.tap(find.text('Send without sound'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('send $_dm quiet silent'));

    await _sendMenu(tester, 'burns');
    await tester.tap(find.text('Disappearing message…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 s'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('send $_dm burns ttl=10'));
  });

  testWidgets('own date and time: the window of the app', (tester) async {
    DateTime? picked;
    await pumpWithClient(
      tester,
      FakeClient(),
      Builder(
        builder: (context) => AppButton(
          label: 'open',
          onPressed: () async => picked = await showAppDateTimePicker(
            context,
            title: 'When',
            initial: DateTime(2026, 12, 23, 15),
            first: DateTime(2026, 12, 23, 14),
            last: DateTime(2027, 12, 23),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.enterText(find.byType(EditableText), '25:00');
    await tester.pumpAndSettle();
    expect(find.text('For example, 18:30'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '9:05');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(picked, DateTime(2027, 1, 5, 9, 5));
  });

  testWidgets('scheduled: "In an hour", the bar above the field, send now, cancel', (tester) async {
    final client = _client();
    await _openChat(tester, client);
    await _sendMenu(tester, 'later');
    await tester.tap(find.text('Schedule…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In an hour'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('schedule $_dm later'));
    expect(client.scheduledItems.single.sendAt, greaterThan(DateTime.now().millisecondsSinceEpoch));

    // The bar appears when the list is read again.
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.scheduled, roomId: _dm, users: []));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Send now'), findsOneWidget);
    await tester.tap(find.text('later'));
    await tester.pumpAndSettle();
    expect(find.text('Scheduled messages'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel sending').last);
    await tester.pumpAndSettle();
    expect(client.calls, contains('cancel s0'));

    client.scheduledItems.add(
      const ScheduledItem(id: 's9', roomId: _dm, sendAt: 1798000000000, text: 'more', hasAttachments: false),
    );
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.scheduled, roomId: _dm, users: []));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Send now'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('send now s9'));
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a disappearing one is closed at the recipient until pressed, no forwarding or copying', (tester) async {
    final client = _client()
      ..timelines = {
        _dm: [message(r'$1', _peer, 'secret', ttl: 10)],
      };
    await _openChat(tester, client);
    expect(client.calls, isNot(contains(r'viewed $1')));
    expect(find.text('secret', findRichText: true), findsNothing);
    expect(find.byIcon(AppIcons.disappearing), findsOneWidget);

    await tester.tap(find.text('10 s'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Reply'), findsOneWidget);
    expect(find.text('Forward'), findsNothing);
    expect(find.text('Copy'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    // Opened: the countdown started, the text is seen.
    client.timelines = {
      _dm: [message(r'$1', _peer, 'secret', ttl: 10, expiresAt: DateTime.now().millisecondsSinceEpoch + 9000)],
    };
    await tester.tap(find.textContaining('Press to open'));
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.timeline, roomId: _dm, users: []));
    await tester.pumpAndSettle();
    expect(client.calls, contains(r'viewed $1'));
    expect(find.text('secret', findRichText: true), findsOneWidget);
  });

  testWidgets('under a spoiler and an own time for a disappearing one', (tester) async {
    final client = _client();
    await _openChat(tester, client);
    await _sendMenu(tester, 'hidden');
    await tester.tap(find.text('Send as spoiler'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('send $_dm ||hidden||'));

    await _sendMenu(tester, 'burns');
    await tester.tap(find.text('Disappearing message…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom time…'));
    await tester.pumpAndSettle();
    final fields = find.descendant(of: find.byType(Dialog), matching: find.byType(AppTextField));
    await tester.enterText(fields.at(1), '2');
    await tester.enterText(fields.at(2), '5');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('send $_dm burns ttl=125'));
  });
}
