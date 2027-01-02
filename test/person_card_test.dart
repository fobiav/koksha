import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/features/contacts/ui/person_card.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

const _anna = 'anna@example.org';

RoomItem _room(String id, RoomKind kind, String title) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: kind,
  title: title,
  peer: kind == RoomKind.dm ? _anna : null,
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
  for (final phone in [false, true]) {
    testWidgets('a person: even tiles, groups in common apart, ${phone ? 'a phone' : 'a computer'}', (tester) async {
      if (phone) {
        debugPhoneOverride = true;
        addTearDown(() => debugPhoneOverride = null);
      }
      final client = FakeClient()
        ..roomList = [_room('!a', RoomKind.dm, 'Anna'), _room('!g', RoomKind.group, 'Hiking')]
        ..people[_anna] = const Person(address: _anna, displayName: 'Anna', birthday: '03-14', hideCommon: false)
        ..notes[_anna] = 'From the mountains'
        ..common = const [CommonRoom(roomId: '!g', kind: RoomKind.group, title: 'Hiking')];
      final c = await pumpWithClient(tester, client, const AppShell(), session: fakeSession);
      if (phone) tester.view.physicalSize = const Size(412, 850);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anna'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(find.text('From the mountains'), findsOneWidget);
      expect(find.widgetWithText(AppButton, 'Close'), findsNothing, reason: 'the cross closes it');
      final labels = phone
          ? ['Call', 'Sound', 'In common', 'Note']
          : ['Call', 'Notifications', 'Groups in common', 'Note'];
      final widths = {
        for (final l in labels)
          tester.getSize(find.ancestor(of: find.text(l), matching: find.byType(AppInk)).first).width.roundToDouble(),
      };
      expect(widths, hasLength(1));

      await tester.tap(find.text(labels[2]));
      await tester.pumpAndSettle();
      expect(find.text('In common with Anna'), findsOneWidget);
      await tester.tap(find.text('Hiking').last);
      await tester.pumpAndSettle();
      expect(find.byType(PersonCard), findsNothing);
      expect(c.read(selectedRoomProvider), '!g');
    });
  }
}
