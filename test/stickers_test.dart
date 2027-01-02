import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/notice_stack.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/chats/ui/sticker_view.dart';
import 'package:koksha/features/chats/ui/youtube_card.dart';
import 'package:koksha/features/settings/ui/stickers_panel.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart' show Positioned, SingleChildScrollView, Stack;

import 'support/fake_client.dart';

const _dm = '!d@example.org';
const _peer = 'anna@example.org';

final _file = Attachment(
  uri: 'koksha-file://example.org/1',
  name: 'cat.png',
  mime: 'image/png',
  size: BigInt.from(4),
  key: 'k',
  sha256: 's1',
);
const _pack = StickerPackRef(uri: 'koksha-file://example.org/p', key: 'k', sha256: 'p', name: 'Animals', own: false);
const _mine = StickerPackRef(uri: 'koksha-file://example.org/m', key: 'k', sha256: 'm', name: 'Mine', own: true);

RoomItem _room({LastMessage? last}) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: _dm,
  kind: RoomKind.dm,
  title: 'Anna',
  peer: _peer,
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
  last: last,
);

Future<void> _open(WidgetTester tester, FakeClient client) async {
  await pumpWithClient(tester, client, const HomeScreen());
  await tester.tap(find.text('Anna').first);
  await _pump(tester);
}

/// Sticker pictures spin a loading indicator, so we wait by frames, not until
/// idle.
Future<void> _pump(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('emoji from the panel are inserted into the field, search', (tester) async {
    final client = FakeClient()..roomList = [_room()];
    await _open(tester, client);
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('😀').last);
    await tester.pumpAndSettle();
    // Tabs, the grid and the message field.
    expect(find.text('😀'), findsAtLeastNWidgets(3));
    await tester.enterText(find.widgetWithText(AppTextField, 'Find emoji'), 'heart');
    await tester.pumpAndSettle();
    expect(find.text('❤️'), findsOneWidget);
  });

  testWidgets('a sticker from the own pack goes at once', (tester) async {
    final client = FakeClient()
      ..roomList = [_room()]
      ..packs = {
        _mine: [Sticker(id: 'cat', emoji: '😺', file: _file)],
      };
    await _open(tester, client);
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await _pump(tester);
    await tester.tap(find.text('Stickers'));
    await _pump(tester);
    expect(find.text('Mine'), findsOneWidget);
    await tester.tap(find.byType(AppLively));
    await _pump(tester);
    expect(client.calls, contains('sticker $_dm cat'));
  });

  testWidgets('favorite stickers: added by right click, have a tab, kept with the account', (tester) async {
    final client = FakeClient()
      ..roomList = [_room()]
      ..packs = {
        _mine: [Sticker(id: 'cat', emoji: '😺', file: _file)],
      };
    await _open(tester, client);
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await _pump(tester);
    await tester.tap(find.text('Stickers'));
    await _pump(tester);
    await tester.tap(find.byType(AppLively).first, buttons: kSecondaryButton);
    await _pump(tester);
    await tester.tap(find.text('Add to favorites'));
    await _pump(tester);
    expect(client.prefs['favorite_stickers'], contains(_file.uri));

    expect(find.byType(AppLively), findsNWidgets(2));
    await tester.tap(find.byType(AppLively).first, buttons: kSecondaryButton);
    await _pump(tester);
    await tester.tap(find.text('Remove from favorites'));
    await _pump(tester);
    expect(find.byType(AppLively), findsOneWidget, reason: 'only in its pack');
    expect(client.prefs['favorite_stickers'], isNull);
  });

  testWidgets('a pack from Telegram is added in the background, with progress', (tester) async {
    final done = Completer<StickerPackRef>();
    final client = FakeClient()
      ..roomList = [_room()]
      ..packs = {_mine: const []}
      ..telegramImport = done;
    await pumpWithClient(
      tester,
      client,
      const Stack(
        children: [
          SingleChildScrollView(child: StickersPanel()),
          Positioned(top: 0, right: 0, child: NoticeStack()),
        ],
      ),
    );
    await tester.tap(find.text('Pack from Telegram'));
    await _pump(tester);
    await tester.enterText(find.byType(AppTextField).last, 't.me/addstickers/cats');
    await tester.tap(find.text('Import').last);
    await _pump(tester);
    // The window is gone, the card shows how it goes.
    expect(find.text('Stickers from Telegram'), findsNothing);
    expect(find.text('Adding stickers'), findsOneWidget);
    client.push(
      const ClientUpdate(
        muted: false,
        kind: UpdateKind.stickerImport,
        roomId: 't.me/addstickers/cats',
        users: [],
        title: 'Cats',
        body: '30/60',
      ),
    );
    await _pump(tester);
    expect(find.text('30 of 60'), findsOneWidget);
    expect(tester.widget<AppProgress>(find.byType(AppProgress)).value, 0.5);
    done.complete(_mine);
    await _pump(tester);
    expect(find.byType(AppProgress), findsNothing);
  });

  testWidgets('a pack from Telegram is updated from its menu', (tester) async {
    final client = FakeClient()
      ..roomList = [_room()]
      ..telegramPacks = {_mine.uri: 'cats'}
      ..packs = {
        _mine: [Sticker(id: 'cat', emoji: '😺', file: _file)],
      };
    await _open(tester, client);
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await _pump(tester);
    await tester.tap(find.text('Stickers'));
    await _pump(tester);
    await tester.tap(find.byTooltip('Mine'), buttons: kSecondaryButton);
    await _pump(tester);
    await tester.tap(find.text('Update from Telegram'));
    await _pump(tester);
    expect(client.calls, contains('update pack Mine'));
    expect(find.text('The pack is updated'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('an own pack is deleted completely after a question', (tester) async {
    final client = FakeClient()
      ..roomList = [_room()]
      ..packs = {
        _mine: [Sticker(id: 'cat', emoji: '😺', file: _file)],
      };
    await _open(tester, client);
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await _pump(tester);
    await tester.tap(find.text('Stickers'));
    await _pump(tester);
    await tester.tap(find.byType(AppLively).first, buttons: kSecondaryButton);
    await _pump(tester);
    await tester.tap(find.text('Add to favorites'));
    await _pump(tester);
    await tester.tap(find.byTooltip('Mine'), buttons: kSecondaryButton);
    await _pump(tester);
    await tester.tap(find.text('Delete completely'));
    await _pump(tester);
    expect(client.calls, isNot(contains('delete pack ${_mine.uri}')));
    await tester.tap(find.text('Delete').last);
    await _pump(tester);
    expect(client.calls, contains('delete pack ${_mine.uri}'));
    expect(client.prefs['favorite_stickers'], isNull);
  });

  testWidgets('a received sticker: preview, adding the pack; the YouTube card', (tester) async {
    final client = FakeClient()
      ..roomList = [
        _room(
          last: const LastMessage(
            sender: _peer,
            senderName: 'anna',
            ts: 1,
            text: '😺',
            kind: ItemKind.message,
            hasAttachments: true,
            disappearing: false,
            sticker: true,
            mine: false,
            read: false,
          ),
        ),
      ]
      ..packs = {
        _pack: [Sticker(id: 'cat', emoji: '😺', file: _file)],
      }
      ..timelines = {
        _dm: [
          message(
            r'$1',
            _peer,
            '',
            attachments: [_file],
            sticker: const StickerInfo(pack: _pack, id: 'cat', emoji: '😺', added: false),
          ),
          message(r'$2', _peer, 'https://youtu.be/dQw4w9WgXcQ', seq: 2, youtube: const ['dQw4w9WgXcQ']),
        ],
      };
    await pumpWithClient(tester, client, const HomeScreen());
    expect(find.text('😺 Sticker'), findsOneWidget);
    await tester.tap(find.text('Anna').first);
    await _pump(tester);
    expect(find.byType(YoutubeCard), findsOneWidget);

    // A press opens the pack; a sticker from it goes to the chat at once,
    // without adding the pack.
    await tester.tap(find.byType(StickerImage).first);
    await _pump(tester);
    await tester.tap(find.byTooltip('Send').last);
    await _pump(tester);
    expect(client.calls, contains('sticker $_dm cat'));
    expect(client.calls, isNot(contains('add pack Animals')));
    expect(find.widgetWithText(AppButton, 'Add pack “Animals”'), findsNothing);

    await tester.tap(find.byType(StickerImage).first, buttons: kSecondaryButton);
    await _pump(tester);
    await tester.tap(find.text('Add pack “Animals”'));
    await _pump(tester);
    await tester.tap(find.widgetWithText(AppButton, 'Add pack “Animals”'));
    await _pump(tester);
    expect(client.calls, contains('add pack Animals'));
    await tester.pump(const Duration(seconds: 4));
  });
}
