import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/chats/ui/composer_hints.dart';
import 'package:koksha/features/contacts/ui/person_card.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

const _group = '!g@example.org';

RoomItem _room({bool mentioned = false, bool quiet = false}) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: _group,
  kind: RoomKind.group,
  title: 'Friends',
  memberCount: 3,
  unread: mentioned ? 12 : 0,
  myRole: Role.member,
  peerDeleted: false,
  unused: false,
  archived: false,
  pinned: false,
  muted: true,
  markedUnread: false,
  mentioned: mentioned,
  mentionsQuiet: false,
  groupMentionsQuiet: quiet,
);

const _list = MentionList(
  people: [
    MentionPick(address: 'anna@example.org', name: 'Anna', text: '@Anna'),
    MentionPick(address: 'max@example.org', name: 'Max Payne', text: '@Max Payne'),
  ],
  groups: [MentionGroup.online, MentionGroup.everyone],
);

void main() {
  test('where a list is asked for', () {
    HintQuery? at(String text, [int? cursor]) => hintQueryOf(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: cursor ?? text.length),
      ),
    );
    expect(at('hi @an'), (sign: '@', at: 3, typed: 'an'));
    expect(at('hi @an there', 6), (sign: '@', at: 3, typed: 'an'));
    expect(at('@'), (sign: '@', at: 0, typed: ''));
    expect(at('anna@example'), isNull);
    expect(at('@\nhi'), isNull);
    expect(at('hi'), isNull);
    expect(at('/we'), (sign: '/', at: 0, typed: 'we'));
    expect(at('/we ri'), isNull);
  });

  testWidgets('somebody is called from the list', (tester) async {
    final client = FakeClient()
      ..roomList = [_room()]
      ..mentions = _list;
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    final field = find.byType(EditableText).last;
    String typed() => tester.widget<EditableText>(field).controller.text;
    List<String> rows() => [for (final t in tester.widgetList<AppListTile>(find.byType(AppListTile))) t.title];

    await tester.enterText(field, 'hey @');
    await tester.pumpAndSettle();
    expect(rows(), ['Anna', 'Max Payne', '@online', '@everyone']);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(typed(), 'hey @Max Payne ');
    expect(rows(), isEmpty);

    await tester.enterText(field, 'hey @pay');
    await tester.pumpAndSettle();
    expect(rows(), ['Max Payne']);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(rows(), isEmpty);

    await tester.enterText(field, '@ev');
    await tester.pumpAndSettle();
    await tester.tap(find.text('@everyone'));
    await tester.pumpAndSettle();
    expect(typed(), '@everyone ');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(client.calls.where((c) => c.contains('@everyone')), hasLength(1));
  });

  testWidgets('a message that calls me is lit, a name opens the profile', (tester) async {
    final client = FakeClient()
      ..roomList = [_room(mentioned: true)]
      ..timelines = {
        _group: [
          message(
            r'$1',
            'max@example.org',
            '@Anna hi',
            spans: [
              plainSpan('@Anna', mention: const SpanMention(user: 'anna@example.org', me: false)),
              plainSpan(' hi'),
            ],
          ),
          message(
            r'$2',
            'anna@example.org',
            '@Sergey hi',
            seq: 2,
            mentionsMe: true,
            spans: [
              plainSpan('@Sergey', mention: const SpanMention(user: 'sergey@example.org', me: true)),
              plainSpan(' hi'),
            ],
          ),
        ],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    expect(find.text('@'), findsOneWidget);
    expect(find.byTooltip('You were mentioned'), findsOneWidget);
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect([for (final r in tester.widgetList<AppMessageRow>(find.byType(AppMessageRow))) r.called], [true, false]);
    expect(find.byType(AppTextMarks), findsOneWidget);

    await tester.tapOnText(find.textRange.ofSubstring('@Anna'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonCard), findsOneWidget);
  });

  testWidgets('mentions are turned off for one chat', (tester) async {
    final client = FakeClient()..roomList = [_room(quiet: true)];
    await pumpWithClient(tester, client, const HomeScreen());
    Future<void> pick(String item) async {
      await tester.tap(find.text('Friends'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }

    await pick('Mentions of me');
    await pick('Mentions of everybody');
    expect(client.calls.where((c) => c.startsWith('mentions')), [
      'mentions $_group me quiet',
      'mentions $_group group loud',
    ]);
  });
}
