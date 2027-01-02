import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_root.dart';
import 'package:koksha/app/app_windows_host.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/desktop/desktop.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/notifications/notifications.dart';
import 'package:koksha/core/video_recorder.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_video.dart';
import 'support/fake_windows.dart';

RoomItem _dm(String id, String name) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: RoomKind.dm,
  title: name,
  myRole: Role.member,
  memberCount: 2,
  unread: 0,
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
  late FakeClient client;

  setUp(() {
    client = FakeClient()
      ..roomList = [_dm('!a', 'Anna'), _dm('!b', 'Bob')]
      ..timelines = {
        '!a': [message('1', 'anna@example.org', 'hello from the window')],
      };
  });

  Future<(ProviderContainer, FakeWindows)> pump(WidgetTester tester) async {
    final windows = FakeWindows(tester.view);
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = ProviderContainer(
      overrides: [
        clientProvider.overrideWithValue(client),
        windowBackendProvider.overrideWithValue(windows),
        desktopShellProvider.overrideWithValue(null),
        videoRecorderProvider.overrideWithValue(FakeVideoRecorder()..supported = false),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const AppWindowsHost(
          child: AppRoot(home: Material(child: HomeScreen())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (c, windows);
  }

  testWidgets('a chat opens in a separate window, the second time it is the same window', (tester) async {
    final (c, windows) = await pump(tester);
    Future<void> openFromMenu() async {
      await tester.tap(find.text('Anna').first, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open in a separate window'));
      await tester.pumpAndSettle();
    }

    await openFromMenu();
    final w = windows.opened.single;
    expect(w.options.title, 'Anna');
    expect(
      find.textContaining('hello from the window'),
      findsOneWidget,
      reason: 'the chat is drawn in a separate window',
    );
    expect(c.read(selectedRoomProvider), isNull, reason: 'the main window stays as it was');

    await openFromMenu();
    expect(windows.opened, hasLength(1));
    expect(w.activations, 1);

    c.read(appWindowsProvider.notifier).setOnTop(const ChatWindowTarget('!a'), true);
    expect(w.onTop, isTrue);

    w.close();
    await tester.pumpAndSettle();
    expect(c.read(appWindowsProvider), isEmpty);
    expect(find.textContaining('hello from the window'), findsNothing);
  });

  testWidgets('the chat was deleted: the window closes', (tester) async {
    final (c, windows) = await pump(tester);
    c.read(appWindowsProvider.notifier).open(const ChatWindowTarget('!a'), 'Anna');
    await tester.pumpAndSettle();
    client.roomList = [_dm('!b', 'Bob')];
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.rooms, users: []));
    await tester.pumpAndSettle();
    expect(windows.opened.single.closed, isTrue);
    expect(c.read(appWindowsProvider), isEmpty);
  });

  testWidgets('the visible chat is the one of the focused window', (tester) async {
    final (c, windows) = await pump(tester);
    c.listen(roomOnScreenProvider, (_, _) {});
    c.read(selectedRoomProvider.notifier).select('!b');
    c.read(appWindowsProvider.notifier).open(const ChatWindowTarget('!a'), 'Anna');
    await tester.pumpAndSettle();
    expect(c.read(roomOnScreenProvider), '!b');
    windows.opened.single.focus(true);
    await tester.pumpAndSettle();
    expect(c.read(roomOnScreenProvider), '!a');
    windows.opened.single.focus(false);
    await tester.pumpAndSettle();
    expect(c.read(roomOnScreenProvider), '!b');
  });
}
