import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/settings/setting.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/features/settings/ui/settings_screen.dart';

import 'support/fake_client.dart';

void main() {
  testWidgets('the other person\'s profile: buttons and the "Files" and "Links" tabs', (tester) async {
    final client = FakeClient()
      ..roomList = [
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!d',
          kind: RoomKind.dm,
          title: 'Anna',
          peer: 'anna@example.org',
          memberCount: 2,
          unread: 0,
          myRole: Role.member,
          peerDeleted: false,
          unused: false,
          archived: false,
          pinned: false,
          muted: false,
          markedUnread: false,
        ),
      ]
      ..timelines = {
        '!d': [
          message(r'$1', 'anna@example.org', 'look https://example.com/page.', seq: 1),
          message(
            r'$2',
            'anna@example.org',
            '',
            seq: 2,
            attachments: [
              Attachment(
                uri: 'u',
                name: 'plan.pdf',
                mime: 'application/pdf',
                size: BigInt.from(2048),
                key: 'k',
                sha256: 's',
              ),
            ],
          ),
        ],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Anna').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Nickname and note'), findsOneWidget);
    expect(find.text('Nothing here yet'), findsOneWidget);

    await tester.tap(find.text('Files'));
    await tester.pumpAndSettle();
    expect(find.text('plan.pdf'), findsNWidgets(2), reason: 'in the chat and in the tab');
    await tester.tap(find.text('Links'));
    await tester.pumpAndSettle();
    expect(
      find.text('https://example.com/page'),
      findsOneWidget,
      reason: 'the full stop at the end is not part of the link',
    );
  });

  testWidgets('the microphone is chosen from the system devices', (tester) async {
    final c = await pumpWithClient(
      tester,
      FakeClient(),
      const SettingsScreen(),
      session: fakeSession,
      overrides: [
        mediaDevicesProvider.overrideWith(
          (_) => Stream.value(const [
            MediaDeviceInfo(id: 'm1', name: 'Headset', kind: MediaKind.microphone),
            MediaDeviceInfo(id: 's1', name: 'Speakers', kind: MediaKind.speaker),
          ]),
        ),
      ],
    );
    await tester.tap(find.text('Voice and microphone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Default').first);
    await tester.pumpAndSettle();
    expect(find.text('Speakers'), findsNothing);
    await tester.tap(find.text('Headset'));
    await tester.pumpAndSettle();
    expect(c.read(settingsProvider.notifier).valueOf(microphoneSetting), 'm1');
  });
}
