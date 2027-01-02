import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/storage/saved_files.dart';
import 'package:koksha/features/chats/ui/attachment_view.dart';
import 'package:koksha/ui/kit/kit.dart';

import 'support/fake_client.dart';

const _group = RoomItem(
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
);

void main() {
  testWidgets('a saved file is shown in its folder, a lost one can be saved again', (tester) async {
    final dir = Directory.systemTemp.createTempSync('koksha-saved');
    addTearDown(() => dir.deleteSync(recursive: true));
    final saved = File('${dir.path}/plan.pdf')..writeAsStringSync('plan');
    final client = FakeClient()
      ..roomList = const [_group]
      ..timelines = {
        '!g': [
          message(
            r'$1',
            'anna@example.org',
            'look',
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
    final c = await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    final row = find.byType(AttachmentView);
    Future<void> menu() async {
      await tester.tapAt(tester.getTopLeft(find.text('plan.pdf')) + const Offset(4, 4), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
    }

    expect(find.descendant(of: row, matching: find.byTooltip('Save')), findsOneWidget);
    await menu();
    expect(find.text('Save to Downloads'), findsOneWidget);
    expect(find.text('Show in folder'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    c.read(savedFilesProvider.notifier).remember('s', saved.path);
    await tester.pumpAndSettle();
    expect(find.descendant(of: row, matching: find.byTooltip('Save')), findsNothing);
    expect(find.descendant(of: row, matching: find.byTooltip('Show in folder')), findsOneWidget);
    expect(find.textContaining('saved'), findsOneWidget);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byTooltip('Show in folder')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final hint = tester.getRect(find.text('Show in folder'));
    expect(hint.overlaps(tester.getRect(find.byType(AppReactionButton))), isFalse, reason: 'both are seen');
    await mouse.removePointer();
    await tester.pumpAndSettle();
    await menu();
    expect(find.text('Show in folder'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(c.read(settingsBackendProvider).load()['files.saved'], contains('plan.pdf'));

    saved.deleteSync();
    await tester.tap(find.byTooltip('Show in folder'));
    await tester.pumpAndSettle();
    expect(find.text('The file is not there any more'), findsOneWidget);
    expect(find.descendant(of: row, matching: find.byTooltip('Save')), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('a directly transferred file is shown in its folder from the menu', (tester) async {
    final file = P2pFile(id: 'F1', name: 'movie.mkv', mime: 'video/x-matroska', size: BigInt.from(2048));
    final client = FakeClient()
      ..roomList = const [_group]
      ..timelines = {
        '!g': [message(r'$1', 'anna@example.org', '', p2p: file)],
      };
    client.transfers['F1'] = P2pTransfer(
      state: P2pState.ready,
      done: file.size,
      peers: 0,
      speed: BigInt.zero,
      note: '',
      path: '/tmp/movie.mkv',
    );
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopLeft(find.text('movie.mkv')) + const Offset(4, 4), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Show in folder'), findsOneWidget);
  });

  testWidgets('sound has a button to save it, a voice message only the menu', (tester) async {
    Attachment sound(String name) =>
        Attachment(uri: name, name: name, mime: 'audio/mp4', size: BigInt.from(2048), key: 'k', sha256: name);
    final client = FakeClient()
      ..roomList = const [_group]
      ..timelines = {
        '!g': [
          message(r'$1', 'anna@example.org', '', attachments: [sound('song.mp3')]),
          message(r'$2', 'anna@example.org', '', attachments: [sound('voice_2026.m4a')]),
        ],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.byType(AudioAttachment), findsNWidgets(2));
    expect(find.byTooltip('Save'), findsOneWidget);
    final voice = tester.getTopLeft(find.byType(AppVoiceMessage));
    for (final at in [
      tester.getTopLeft(find.text('song.mp3')) + const Offset(4, 4),
      // The button, and the gap between it and the wave.
      voice + const Offset(20, 20),
      voice + const Offset(46, 20),
    ]) {
      await tester.tapAt(at, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.text('Save to Downloads'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
    }
  });
}
