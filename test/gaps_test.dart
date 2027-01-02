import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/icon_audit.dart';

RoomItem _dm(String id, String title) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: RoomKind.dm,
  title: title,
  peer: '$title@example.org',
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
  testWidgets('what lights up never touches its neighbours or the edges: chats, their menus, the header', (
    tester,
  ) async {
    final client = FakeClient()..roomList = [_dm('!a', 'Anna'), _dm('!b', 'Boris'), _dm('!c', 'Vera')];
    await pumpWithClient(tester, client, const HomeScreen(), session: fakeSession);
    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    expect(auditGaps(tester), isEmpty);

    await tester.tap(find.text('Boris'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(auditGaps(tester), isEmpty);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(auditGaps(tester), isEmpty);
  });

  testWidgets('a drop-down list', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        home: Scaffold(
          body: Center(
            child: AppSelect<int>(value: 1, options: const [(1, 'One'), (2, 'Two'), (3, 'Three')], onChanged: (_) {}),
          ),
        ),
      ),
    );
    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    expect(find.text('Three'), findsOneWidget);
    expect(auditGaps(tester), isEmpty);
  });
}
