import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/accounts/accounts.dart';
import 'package:koksha/core/accounts/profile.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/messaging/prefs.dart';
import 'package:koksha/core/secrets/secret_store.dart';
import 'package:koksha/features/settings/ui/profile_panel.dart';
import 'package:koksha/features/spaces/ui/members_column.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

const _anna = 'anna@example.org';

RoomItem _room(
  String id,
  RoomKind kind, {
  String title = 'Anna',
  Role role = Role.member,
  String? peer,
  bool canInvite = false,
  int proposals = 0,
  ChannelInfo? channel,
}) => RoomItem(
  canInvite: canInvite,
  canCreateChannels: canInvite,
  proposals: proposals,
  roomId: id,
  kind: kind,
  title: title,
  peer: peer,
  memberCount: 2,
  unread: 0,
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

MemberItem _member(String address, String name, Role role) => MemberItem(
  address: address,
  displayName: name,
  role: role,
  active: true,
  canInvite: false,
  canCreateChannels: false,
);

SpaceItem _space({Role role = Role.owner, bool canInvite = true, int proposals = 0}) => SpaceItem(
  space: _room('!s', RoomKind.space, title: 'Friends', role: role, canInvite: canInvite, proposals: proposals),
  channels: [
    _room(
      '!ch',
      RoomKind.channel,
      title: 'general',
      role: role,
      channel: const ChannelInfo(parent: '!s', voice: false, private: false, position: 0),
    ),
  ],
  unread: 0,
);

Future<void> _menuOn(WidgetTester tester, Finder f) async {
  await tester.tap(f, buttons: kSecondaryButton);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('delete a chat: for myself at once, for both with the password', (tester) async {
    final client = FakeClient()..roomList = [_room('!d', RoomKind.dm, peer: _anna)];
    await pumpWithClient(tester, client, const HomeScreen(), session: fakeSession);
    await _menuOn(tester, find.text('Anna'));
    await _tap(tester, 'Delete chat');
    await _tap(tester, 'Delete');
    expect(client.calls, contains('delete me !d'));

    await _menuOn(tester, find.text('Anna'));
    await _tap(tester, 'Delete chat');
    await _tap(tester, 'Also delete for Anna');
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await _tap(tester, 'Delete');
    expect(find.text('Wrong password'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, client.password);
    await _tap(tester, 'Delete');
    expect(client.calls, contains('delete all !d'));
  });

  testWidgets('a contact request with a message is seen in the chat list', (tester) async {
    final client = FakeClient()
      ..contactsView = const ContactsView(
        contacts: [],
        incoming: [
          RequestItem(
            id: 'r1',
            person: Person(hideCommon: false, address: _anna, displayName: 'Anna'),
            note: 'this is me from work',
            createdAt: 0,
          ),
        ],
        outgoing: [],
        blocked: [],
      );
    await pumpWithClient(tester, client, const HomeScreen());
    expect(find.text('“this is me from work”'), findsOneWidget);
    await _tap(tester, 'Accept');
    expect(client.calls, contains('accept r1'));
  });

  testWidgets('a personal invite from a link adds to contacts', (tester) async {
    final client = FakeClient();
    final c = await pumpWithClient(tester, client, const HomeScreen());
    c.read(pendingFriendInviteProvider.notifier).set((from: _anna, code: 'C1'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Add contact');
    expect(client.calls, contains('request $_anna code=C1'));
    expect(find.text('Added to contacts'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a contact\'s birthday: a hint once a day', (tester) async {
    final now = DateTime.now();
    String two(int n) => '$n'.padLeft(2, '0');
    final client = FakeClient()
      ..contactsView = ContactsView(
        contacts: [
          Person(hideCommon: false, address: _anna, displayName: 'Anna', birthday: '${two(now.month)}-${two(now.day)}'),
        ],
        incoming: const [],
        outgoing: const [],
        blocked: const [],
      );
    final c = await pumpWithClient(tester, client, const HomeScreen());
    expect(find.textContaining("It is Anna's birthday"), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.contacts, users: []));
    await tester.pumpAndSettle();
    expect(find.textContaining("It is Anna's birthday"), findsNothing);
    expect(c.read(clientProvider), client);
  });

  testWidgets('member menu: admin, invitations, remove', (tester) async {
    final client = FakeClient()
      ..spaceList = [_space()]
      ..roomList = [_space().space, ..._space().channels]
      ..memberList = [_member('me@example.org', 'Me', Role.owner), _member(_anna, 'Anna', Role.member)];
    await pumpWithClient(tester, client, const MembersColumn(spaceId: '!s', wide: true));
    await _menuOn(tester, find.text('Anna'));
    await _tap(tester, 'Make admin');
    expect(client.calls, contains('role !s $_anna admin'));
    await _menuOn(tester, find.text('Anna'));
    await _tap(tester, 'Allow inviting');
    expect(client.calls, contains('invite right $_anna true'));
    await _menuOn(tester, find.text('Anna'));
    await _tap(tester, 'Remove from the server');
    await _tap(tester, 'Remove');
    expect(client.calls, contains('kick !s $_anna'));
  });

  testWidgets('without the right to invite: suggest a member', (tester) async {
    final s = _space(role: Role.member, canInvite: false);
    final client = FakeClient()
      ..spaceList = [s]
      ..roomList = [s.space, ...s.channels]
      ..memberList = [_member('me@example.org', 'Me', Role.member)]
      ..contactsView = const ContactsView(
        contacts: [Person(hideCommon: false, address: _anna, displayName: 'Anna')],
        incoming: [],
        outgoing: [],
        blocked: [],
      );
    await pumpWithClient(tester, client, const MembersColumn(spaceId: '!s', wide: true));
    await _tap(tester, 'Suggest a member');
    await _tap(tester, 'Suggest');
    expect(client.calls, contains('propose $_anna'));
    expect(find.text('Suggested'), findsOneWidget);
  });

  testWidgets('server: suggestions, channel access, deleting a channel', (tester) async {
    final s = _space(proposals: 1);
    final client = FakeClient()
      ..spaceList = [s]
      ..roomList = [s.space, ...s.channels]
      ..memberList = [_member('me@example.org', 'Me', Role.owner), _member(_anna, 'Anna', Role.member)]
      ..proposalList = {
        '!s': const [ProposalItem(address: 'gleb@example.org', name: 'Gleb', by: _anna, byName: 'Anna', at: 0)],
      };
    await pumpWithClient(tester, client, const HomeScreen(), session: fakeSession);
    await _tap(tester, 'Servers');
    await _tap(tester, 'Friends');
    await tester.tap(find.byTooltip('Server menu · suggestions: 1'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Suggested members: 1');
    expect(find.text('Suggested by Anna'), findsOneWidget);
    await _tap(tester, 'Accept');
    expect(client.calls, contains('answer gleb@example.org true'));
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();

    await _menuOn(tester, find.text('general').first);
    await _tap(tester, 'Who sees the channel');
    await _tap(tester, 'Private: only chosen members and admins');
    await _tap(tester, 'Save');
    expect(client.calls, contains('access !ch true $_anna'));

    await _menuOn(tester, find.text('general').first);
    await _tap(tester, 'Delete channel');
    await _tap(tester, 'Delete');
    expect(client.calls, contains('delete all !ch'));
  });

  testWidgets('profile: first and last name, gender, colour', (tester) async {
    final client = FakeClient();
    final saved = <String>[];
    var names = const Names(nickname: 'Sergey', first: '', last: '', style: NameStyle.nickname);
    String compose(Names n) => switch (n.style) {
      NameStyle.nickname => n.nickname,
      NameStyle.between => '${n.first} "${n.nickname}" ${n.last}',
      _ => '${n.first} ${n.last}',
    };
    final c = await pumpWithClient(
      tester,
      client,
      const SingleChildScrollView(child: ProfilePanel()),
      session: fakeSession,
      overrides: [
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        renameFnProvider.overrideWithValue((s, n) async {
          names = n;
          return s;
        }),
        profileFnsProvider.overrideWithValue(
          ProfileFns(
            read: (_) async => MyProfile(hideCommon: false, names: names, admin: false, color: '#FF0000'),
            color: (_, c) async => saved.add('color $c'),
            hideCommon: (_, on) async {},
            compose: compose,
          ),
        ),
      ],
    );
    await c.read(accountsProvider.notifier).add(fakeSession);
    await tester.pumpAndSettle();

    // An emoji goes to the end of the nickname.
    await tester.tap(find.text('Change').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add an emoji'));
    await tester.pumpAndSettle();
    tester.widget<AppEmojiPicker>(find.byType(AppEmojiPicker)).onPicked('🦊');
    await _tap(tester, 'Save');
    expect(names.nickname, 'Sergey🦊');

    // There is no name yet: it is asked for before being shown.
    await _tap(tester, 'Show first and last name');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Anna');
    await tester.enterText(find.byType(TextField).last, 'Brown');
    await _tap(tester, 'Save');
    expect((names.first, names.last, names.style), ('Anna', 'Brown', NameStyle.between));
    expect(find.text('Anna "Sergey🦊" Brown'), findsNWidgets(2), reason: 'the choice and the preview');
    await _tap(tester, 'Show first and last name');
    expect(names.style, NameStyle.nickname);

    await tester.tap(find.byTooltip('Restore the usual colour'));
    await tester.pumpAndSettle();
    expect(saved, contains('color null'));

    await tester.tap(find.text('Not set').first);
    await tester.pumpAndSettle();
    await _tap(tester, 'Female');
    expect(c.read(clientPrefProvider(genderPref)), 'f');
    expect(c.read(feminineProvider), true);
  });
}
