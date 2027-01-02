import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/contacts/ui/person_card.dart';
import 'package:koksha/features/spaces/ui/members_column.dart';
import 'package:koksha/features/spaces/ui/space_dialogs.dart';
import 'package:koksha/features/spaces/ui/space_invite_card.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

RoomItem _room(
  String id,
  RoomKind kind,
  String title, {
  ChannelInfo? channel,
  int unread = 0,
  Role role = Role.owner,
}) => RoomItem(
  canInvite: role != Role.member,
  canCreateChannels: role != Role.member,
  proposals: 0,
  roomId: id,
  kind: kind,
  title: title,
  memberCount: 2,
  unread: unread,
  myRole: role,
  peerDeleted: false,
  unused: false,
  archived: false,
  pinned: false,
  muted: false,
  markedUnread: false,
  mentioned: false,
  mentionsQuiet: false,
  groupMentionsQuiet: false,
  channel: channel,
);

const _space = '!s@example.org';

RoomItem _channel(String id, String title, int pos, {bool voice = false, int unread = 0}) => _room(
  id,
  RoomKind.channel,
  title,
  unread: unread,
  channel: ChannelInfo(parent: _space, voice: voice, private: false, position: pos),
);

SpaceItem _friends({Role role = Role.owner}) => SpaceItem(
  space: _room(_space, RoomKind.space, 'Friends', role: role),
  channels: [_channel('!a@example.org', 'general', 0, unread: 2), _channel('!b@example.org', 'Voice', 1, voice: true)],
  unread: 2,
);

/// Open a server from the list.
Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('Friends'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('empty: create a server', (tester) async {
    final client = FakeClient()
      ..contactsView = const ContactsView(
        contacts: [Person(hideCommon: false, address: 'anna@example.org', displayName: 'Anna')],
        incoming: [],
        outgoing: [],
        blocked: [],
      );
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No servers yet'), findsOneWidget);

    await tester.tap(find.text('Create a server'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Friends');
    await tester.tap(find.text('Anna'));
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();
    expect(client.calls, contains('space Friends'));
    expect(client.calls.where((c) => c.startsWith('invite ') && c.contains(' anna@example.org ')), hasLength(1));
  });

  testWidgets('server channels, opening a channel, moving', (tester) async {
    final client = FakeClient()
      ..spaceList = [_friends()]
      ..roomList = [..._friends().channels]
      ..timelines = {
        '!a@example.org': [message(r'$1', 'anna@example.org', 'hi all')],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    await _open(tester);
    expect(find.text('TEXT CHANNELS'), findsOneWidget);
    expect(find.text('Voice'), findsOneWidget);
    // The first text channel opens at once.
    expect(find.text('hi all'), findsWidgets);

    // Right button on a channel: "Move down" swaps two channels.
    await tester.tap(find.text('general').first, buttons: 2);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move down'));
    await tester.pumpAndSettle();
    expect(client.calls, containsAll(['move !b@example.org 0', 'move !a@example.org 1']));
  });

  testWidgets('a server and a channel are muted from their menus', (tester) async {
    final client = FakeClient()..spaceList = [_friends()];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    Future<void> mute(String title, String time) async {
      await tester.tap(find.text(title).first, buttons: 2);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(time));
      await tester.pumpAndSettle();
    }

    await mute('Friends', 'Forever');
    expect(client.calls, contains('mute $_space forever'));
    await _open(tester);
    await mute('general', 'Forever');
    expect(client.calls, contains('mute !a@example.org forever'));
  });

  testWidgets('another tab brings back the place in it, unread stays until a press', (tester) async {
    final client = FakeClient()
      ..spaceList = [_friends()]
      ..roomList = [_room('!g@example.org', RoomKind.group, 'Family', unread: 1), ..._friends().channels]
      ..timelines = {
        '!a@example.org': [message(r'$1', 'anna@example.org', 'hi all')],
        '!g@example.org': [message(r'$2', 'anna@example.org', 'dinner at seven')],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    expect(client.calls, contains(r'read $2'));
    client.calls.clear();
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    await _open(tester);
    expect(find.text('hi all'), findsOneWidget);
    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();
    expect(find.text('dinner at seven'), findsOneWidget);
    expect(client.calls.where((c) => c.startsWith(r'read $2')), isEmpty);
    await tester.tap(find.text('dinner at seven'));
    await tester.pumpAndSettle();
    expect(client.calls, contains(r'read $2'));
    client.calls.clear();
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    expect(find.text('hi all'), findsOneWidget);
    expect(client.calls.where((c) => c.startsWith('read ')), isEmpty);
  });

  testWidgets('invite: a message to a contact, the link and a new link', (tester) async {
    final client = FakeClient()
      ..spaceList = [_friends()]
      ..contactsView = const ContactsView(
        contacts: [Person(hideCommon: false, address: 'boris@example.org', displayName: 'Boris')],
        incoming: [],
        outgoing: [],
        blocked: [],
      );
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    await _open(tester);
    await tester.tap(find.byTooltip('Invite'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Invite'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('invite $_space boris@example.org history=true'));
    expect(find.text('Invite sent'), findsOneWidget);
    expect(find.textContaining('code=OLD'), findsOneWidget);
    // The one who invites decides whether newcomers see earlier messages.
    expect(find.textContaining('history=1'), findsOneWidget);
    await tester.tap(find.text('Show earlier messages to new members'));
    await tester.pumpAndSettle();
    expect(find.textContaining('history=1'), findsNothing);
    expect(client.calls, contains('invite $_space false history=false'));
    await tester.tap(find.text('New link'));
    await tester.pumpAndSettle();
    expect(find.textContaining('code=NEW'), findsOneWidget);
    expect(client.calls, containsAll(['invite $_space false history=true', 'invite $_space true history=false']));
    await tester.pump(const Duration(seconds: 4)); // the "link no longer works" toast fades
  });

  testWidgets('an invite in a message: join, decline, already inside', (tester) async {
    final client = FakeClient();
    const invite = SpaceInviteCard(space: _space, code: 'X', history: '1.s.a@b', name: 'Friends', alone: true);
    final item = message('e1', 'anna@example.org', 'https://example.org/join#…', spaceInvite: invite);
    await pumpWithClient(tester, client, SpaceInviteView(invite: invite, item: item));
    expect(find.text('Friends'), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, 'Join'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('join $_space X 1.s.a@b'));
    await tester.tap(find.widgetWithText(AppButton, 'Decline'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('dismiss e1'));

    client.spaceList = [_friends()];
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.rooms, users: []));
    await tester.pumpAndSettle();
    expect(find.text('Open server'), findsOneWidget);
    expect(find.text('Join'), findsNothing);
  });

  testWidgets('a member is not offered to invite and create channels', (tester) async {
    final client = FakeClient()..spaceList = [_friends(role: Role.member)];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    await _open(tester);
    expect(find.byTooltip('Invite'), findsNothing);
    expect(find.byTooltip('New channel'), findsNothing);
  });

  testWidgets('an invite link from the system: ask and join', (tester) async {
    final client = FakeClient();
    final c = await pumpWithClient(tester, client, const HomeScreen());
    c.read(pendingSpaceInviteProvider.notifier).set(const SpaceCode(space: '!x@other.org', code: 'K'));
    await tester.pumpAndSettle();
    expect(find.textContaining('other.org'), findsOneWidget);
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    expect(client.calls, contains('join !x@other.org K'));
  });

  testWidgets('voice channel: who is inside, joining by a press', (tester) async {
    final client = FakeClient()
      ..spaceList = [_friends()]
      ..roomList = [..._friends().channels]
      ..callList = [
        CallInfo(
          callId: 'c1',
          roomId: '!b@example.org',
          startedBy: 'anna@example.org',
          startedAt: 1,
          members: [
            CallMemberInfo(
              muted: false,
              user: 'anna@example.org',
              name: 'Anna',
              deviceId: 'd1',
              joinedAt: 1,
              me: false,
            ),
            CallMemberInfo(
              muted: false,
              user: 'anna@example.org',
              name: 'Anna',
              deviceId: 'd2',
              joinedAt: 1,
              me: false,
            ),
          ],
        ),
      ];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    await _open(tester);
    expect(find.text('Anna'), findsOneWidget);
    // The chat button opens the channel without joining the call.
    await tester.tap(find.byTooltip('Voice channel chat').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide chat'), findsWidgets);
    expect(client.calls, isNot(contains('join !b@example.org')));
    await tester.tap(find.text('Voice').first);
    await tester.pumpAndSettle();
    expect(client.calls, contains('join !b@example.org'));
    await tester.pump(const Duration(seconds: 4));
  });

  test('a call in a channel does not count as incoming', () {
    final client = FakeClient()
      ..roomList = [..._friends().channels]
      ..callList = [
        CallInfo(
          callId: 'c1',
          roomId: '!b@example.org',
          startedBy: 'anna@example.org',
          startedAt: 1,
          members: [
            CallMemberInfo(
              muted: false,
              user: 'anna@example.org',
              name: 'Anna',
              deviceId: 'd1',
              joinedAt: 1,
              me: false,
            ),
          ],
        ),
      ];
    final c = ProviderContainer(overrides: [clientProvider.overrideWithValue(client)]);
    addTearDown(c.dispose);
    expect(c.read(incomingCallProvider), isNull);
  });

  test('moving channels changes only the shifted places', () {
    final s = _friends();
    expect(reorderedPositions(s.channels, 1, -1), {'!b@example.org': 0, '!a@example.org': 1});
    expect(reorderedPositions(s.channels, 0, -1), isEmpty);
  });

  testWidgets('channel members: the strip, the list with names, the card', (tester) async {
    MemberItem person(String name, Role role) => MemberItem(
      canInvite: true,
      canCreateChannels: false,
      address: '$name@example.org',
      displayName: name,
      role: role,
      active: true,
    );
    final client = FakeClient()
      ..spaceList = [_friends()]
      ..roomList = [..._friends().channels]
      ..presence = {
        'Anna@example.org': const PresenceInfo(
          user: 'Anna@example.org',
          activity: PresenceActivity.online,
          phone: false,
        ),
      }
      ..memberList = [person('Anna', Role.owner), person('Bob', Role.member)];
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.byType(AppMembersRail), findsOneWidget);
    // An avatar opens the person, the strip stays.
    await tester.tap(find.descendant(of: find.byType(AppMembersRail), matching: find.byTooltip('Bob')));
    await tester.pumpAndSettle();
    expect(find.byType(PersonCard), findsOneWidget);
    expect(find.byType(AppMembersRail), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    // The edge is pulled out and back.
    final edge = find.byKey(const ValueKey('members edge'));
    await tester.drag(edge, const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(MembersColumn).last).width, 260);
    await tester.drag(edge, const Offset(170, 0));
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsNothing);
    await tester.tap(find.byTooltip('Show the list with names'));
    await tester.pumpAndSettle();
    expect(find.text('ONLINE — 1'), findsOneWidget);
    expect(find.text('OFFLINE — 1'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    // The header button hides members completely.
    await tester.tap(find.byTooltip('Members'));
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsNothing);
    expect(find.byType(AppMembersRail), findsNothing);
  });

  testWidgets('channels are created only by those allowed', (tester) async {
    for (final (role, shown) in [(Role.member, false), (Role.admin, true)]) {
      final client = FakeClient()
        ..spaceList = [_friends(role: role)]
        ..roomList = [..._friends().channels];
      await pumpWithClient(tester, client, HomeScreen(key: ValueKey(role)));
      await tester.tap(find.text('Servers'));
      await tester.pumpAndSettle();
      await _open(tester);
      expect(find.byTooltip('New channel'), shown ? findsNWidgets(2) : findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
