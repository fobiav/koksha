import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/app/navigation.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

const _room = RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: '!a',
  kind: RoomKind.dm,
  title: 'Anna',
  peer: 'Anna@example.org',
  memberCount: 2,
  unread: 0,
  myRole: Role.member,
  peerDeleted: false,
  archived: false,
  pinned: false,
  muted: false,
  markedUnread: false,
);

void main() {
  testWidgets('"Back" of a phone closes what was opened last, then hides the app', (tester) async {
    final c = await pumpWithClient(
      tester,
      FakeClient()..roomList = [_room],
      const AppBackHost(child: AppShell()),
      session: fakeSession,
    );
    tester.view.physicalSize = const Size(400, 850);
    await tester.pumpAndSettle();
    var hidden = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') hidden++;
      return null;
    });
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    expect(c.read(selectedRoomProvider), '!a');
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await tester.pumpAndSettle();
    expect(find.byType(AppEmojiPicker), findsOneWidget);
    await back();
    expect(find.byType(AppEmojiPicker), findsNothing);
    expect(c.read(selectedRoomProvider), '!a');

    c.read(navigationProvider.notifier).open(AppSection.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBackButton), findsWidgets);
    await back();
    expect(find.text('Sounds'), findsOneWidget, reason: 'the list of sections');
    await back();
    expect(find.byType(AppWindowPanel), findsNothing);

    await back();
    expect(c.read(selectedRoomProvider), isNull);
    expect(hidden, 0);
    await back();
    expect(hidden, 1);
  });

  testWidgets('the app stays clear of the system bars and the keyboard', (tester) async {
    addTearDown(tester.view.reset);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800)
      ..viewPadding = const FakeViewPadding(top: 40, bottom: 24)
      ..padding = const FakeViewPadding(top: 40, bottom: 24);
    late MediaQueryData inside;
    const content = ValueKey('content');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        builder: (_, child) => AppSafeFrame(child: child!),
        home: Builder(
          builder: (context) {
            inside = MediaQuery.of(context);
            return const SizedBox.expand(key: content);
          },
        ),
      ),
    );
    expect(tester.getRect(find.byKey(content)), const Rect.fromLTRB(0, 40, 400, 776));
    expect(inside.size, const Size(400, 736));
    expect(inside.padding, EdgeInsets.zero);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(tester.getRect(find.byKey(content)), const Rect.fromLTRB(0, 40, 400, 500));
  });
}
