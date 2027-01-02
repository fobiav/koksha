// A part of a message with a menu of its own: the menu of the message does not open under it.

import 'dart:io';

import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/storage/file_cache.dart';
import 'package:koksha/features/chats/ui/attachment_view.dart';
import 'package:koksha/features/contacts/ui/person_avatar.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';

void main() {
  testWidgets('one menu opens, and a press past it closes everything', (tester) async {
    final cache = Directory.systemTemp.createTempSync('koksha-menus');
    addTearDown(() => cache.deleteSync(recursive: true));
    File('assets/tray/tray_64.png').copySync('${cache.path}/s');
    final client = FakeClient()
      ..roomList = [
        const RoomItem(
          canInvite: true,
          canCreateChannels: true,
          proposals: 0,
          roomId: '!g',
          kind: RoomKind.group,
          title: 'Friends',
          memberCount: 3,
          unread: 0,
          myRole: Role.owner,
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
        '!g': [
          message(
            r'$1',
            'anna@example.org',
            'look',
            attachments: [
              Attachment(uri: 'u', name: 'a.png', mime: 'image/png', size: BigInt.one, key: 'k', sha256: 's'),
            ],
          ),
        ],
      };
    await pumpWithClient(
      tester,
      client,
      const HomeScreen(),
      overrides: [fileCacheProvider.overrideWith((_) => FileCache(cache.path))],
    );
    // Read before it is shown: files are not read while the clock of a test stands.
    final file = FileImage(File('${cache.path}${Platform.pathSeparator}s'));
    await tester.runAsync(() => precacheImage(file, tester.element(find.byType(HomeScreen))));
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    final picture = find.descendant(of: find.byType(AttachmentView), matching: find.byType(Image));
    await tester.pumpAndSettle();
    expect(tester.getSize(picture).width, greaterThan(20));
    final menu = find.byWidgetPredicate((w) => w is PopupMenuEntry);
    final avatar = find.byWidgetPredicate((w) => w is PersonAvatar && w.address == 'anna@example.org');

    for (final (place, item) in [
      (picture, 'Copy picture'),
      (avatar.first, 'Profile'),
      (find.text('look', findRichText: true).last, 'Reply'),
    ]) {
      await tester.tap(place, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.text(item), findsOneWidget);
      await tester.tapAt(const Offset(1200, 60));
      await tester.pumpAndSettle();
      expect(menu, findsNothing, reason: 'the menu with "$item" was the only one');
    }
  });
}
