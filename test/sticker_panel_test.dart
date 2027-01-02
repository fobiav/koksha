import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/shell/home_screen.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/features/chats/ui/sticker_view.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart' show ValueKey;

import 'support/fake_client.dart';

const _dm = '!d@example.org';
const _peer = 'anna@example.org';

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
  testWidgets('packs in one list: a picture scrolls to its pack, the search finds by name and by meaning', (
    tester,
  ) async {
    Attachment file(String id) =>
        Attachment(uri: id, name: '$id.png', mime: 'image/png', size: BigInt.from(4), key: 'k', sha256: id);
    final client = FakeClient()
      ..roomList = [_room()]
      ..added = {_pack.uri}
      ..packs = {
        _mine: [for (var i = 0; i < 40; i++) Sticker(id: 'cat$i', emoji: '😺', file: file('cat$i'))],
        _pack: [for (var i = 0; i < 40; i++) Sticker(id: 'dog$i', emoji: i == 0 ? '❤️' : '🐶', file: file('dog$i'))],
      };
    await _open(tester, client);
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await _pump(tester);
    await tester.tap(find.text('Stickers'));
    await _pump(tester);
    final row = tester.getSize(find.byType(AppLively).first).width * 5;
    expect(row, closeTo(tester.getSize(find.byType(ComposerPanel)).width, 24), reason: 'five in a row');
    await tester.tap(find.byTooltip('Animals'));
    await _pump(tester);
    await _pump(tester);
    expect(find.text('Animals').hitTestable(), findsOneWidget);
    expect(find.byKey(const ValueKey('dog0')).hitTestable(), findsOneWidget);

    final field = find.descendant(of: find.byType(ComposerPanel), matching: find.byType(AppTextField));
    await tester.enterText(field, 'heart');
    await _pump(tester);
    expect(find.byType(AppLively), findsOneWidget);
    await tester.enterText(field, 'mine');
    await _pump(tester);
    expect(find.byKey(const ValueKey('cat0')), findsOneWidget);
    expect(find.byKey(const ValueKey('dog0')), findsNothing);
  });
}
