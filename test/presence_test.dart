import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/format.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/messaging/presence.dart';
import 'package:koksha/l10n/l10n_en.dart';
import 'package:koksha/ui/kit/kit.dart';

import 'support/fake_client.dart';

void main() {
  final l = L10nEn();

  test('"online" and last seen labels', () {
    final now = DateTime(2026, 12, 20, 15);
    expect(presenceText(null, l), isNull);
    expect(
      presenceText(
        const PresenceInfo(user: 'a@b', activity: PresenceActivity.online, status: UserStatus.dnd, phone: false),
        l,
      ),
      'do not disturb',
    );
    expect(
      presenceText(const PresenceInfo(user: 'a@b', activity: PresenceActivity.online, phone: true), l),
      'online from a phone',
    );
    expect(presenceText(const PresenceInfo(user: 'a@b', activity: PresenceActivity.idle, phone: false), l), 'sleeping');
    expect(presenceText(const PresenceInfo(user: 'a@b', activity: PresenceActivity.offline, phone: false), l), isNull);
    final yesterday = DateTime(2026, 12, 19, 9, 5).millisecondsSinceEpoch;
    expect(formatLastSeen(yesterday, l, now: now), 'yesterday at 09:05');
    final today = DateTime(2026, 12, 20, 14, 30).millisecondsSinceEpoch;
    expect(formatLastSeen(today, l, now: now), '14:30');
    final old = DateTime(2026, 12, 1, 8).millisecondsSinceEpoch;
    expect(formatLastSeen(old, l, now: now), '1 Dec at 08:00');
    expect(
      presenceDot(const PresenceInfo(user: 'a@b', activity: PresenceActivity.offline, phone: false)),
      AppPresenceDot.offline,
    );
    expect(
      presenceDot(
        const PresenceInfo(user: 'a@b', activity: PresenceActivity.online, status: UserStatus.busy, phone: false),
      ),
      AppPresenceDot.busy,
    );
  });

  test('a phone beside the avatar only while the person is here from it', () {
    PresenceInfo info(PresenceActivity activity, {required bool phone}) =>
        PresenceInfo(user: 'a@b', activity: activity, phone: phone);
    expect(onPhone(info(PresenceActivity.online, phone: true)), isTrue);
    expect(onPhone(info(PresenceActivity.online, phone: false)), isFalse);
    expect(onPhone(info(PresenceActivity.offline, phone: true)), isFalse);
    expect(onPhone(null), isFalse);
  });

  testWidgets('a status chosen for a time ends by itself', (tester) async {
    final client = FakeClient();
    final c = await pumpWithClient(tester, client, const SizedBox());
    c.listen(privacyProvider, (_, _) {});
    PrivacySettings dnd(Duration left) => PrivacySettings(
      status: UserStatus.dnd,
      statusUntil: DateTime.now().add(left).millisecondsSinceEpoch,
      showOnline: ShowOnlineTo.contacts,
      showOnlineAllow: const ['a@b'],
      receipts: false,
    );
    await c.read(privacyProvider.notifier).save(dnd(const Duration(hours: 1)));
    expect(c.read(privacyProvider)!.status, UserStatus.dnd);
    // It ended while the app was closed: another device has not told the server either.
    client
      ..privacySettings = dnd(const Duration(minutes: -5))
      ..push(const ClientUpdate(muted: false, kind: UpdateKind.privacy, users: []));
    await tester.pump();
    await tester.pump();
    expect(c.read(privacyProvider)!.status, UserStatus.online);
    await tester.pump(const Duration(milliseconds: 1));
    final p = client.privacySettings;
    expect((p.status, p.statusUntil), (UserStatus.online, null));
    expect((p.showOnline, p.showOnlineAllow.single, p.receipts), (ShowOnlineTo.contacts, 'a@b', false));
  });

  testWidgets('an hour without actions is "sleeping", an action is online again', (tester) async {
    final sent = <bool>[];
    final t = IdleTracker(sent.add, after: const Duration(minutes: 1));
    await tester.pump(const Duration(seconds: 30));
    t.touch();
    await tester.pump(const Duration(seconds: 50));
    expect(sent, isEmpty);
    await tester.pump(const Duration(seconds: 20));
    expect(sent, [true]);
    t.touch();
    expect(sent, [true, false]);
    t.dispose();
  });

  testWidgets('actions in other programs and a call keep the person awake', (tester) async {
    final sent = <bool>[];
    Duration? still = const Duration(seconds: 20);
    var call = false;
    final t = IdleTracker(sent.add, after: const Duration(minutes: 10), untouched: () => still, inCall: () => call);
    await tester.pump(const Duration(minutes: 11));
    expect(sent, isEmpty, reason: 'busy in another program');
    still = const Duration(minutes: 30);
    await tester.pump(const Duration(minutes: 10));
    expect(sent, [true]);
    call = true;
    await tester.pump(const Duration(minutes: 1));
    expect(sent, [true, false]);
    call = false;
    await tester.pump(const Duration(minutes: 1));
    expect(sent.last, isTrue);
    still = Duration.zero;
    await tester.pump(const Duration(minutes: 1));
    expect(sent.last, isFalse, reason: 'back, though not in the app');
    t.dispose();
  });

  testWidgets('"online" in the direct chat header and two ticks on a read message', (tester) async {
    const peer = 'anna@example.org';
    final client = FakeClient()
      ..roomList = [
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!d@example.org',
          kind: RoomKind.dm,
          title: 'Anna',
          peer: peer,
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
        '!d@example.org': [
          message(r'$1', 'me@example.org', 'read', seq: 1, mine: true, read: true),
          message(r'$2', 'me@example.org', 'not yet', seq: 2, mine: true),
        ],
      }
      ..presence = {
        peer: const PresenceInfo(
          user: peer,
          activity: PresenceActivity.online,
          status: UserStatus.online,
          phone: false,
        ),
      };
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    expect(find.text('online'), findsOneWidget);
    expect(find.byIcon(AppIcons.readByOthers), findsOneWidget);
    expect(find.byIcon(AppIcons.sent), findsOneWidget);

    client.presence[peer] = const PresenceInfo(user: peer, activity: PresenceActivity.idle, phone: false);
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.presence, users: [peer]));
    await tester.pumpAndSettle();
    expect(find.text('sleeping'), findsOneWidget);
  });
}
