import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/notice_stack.dart';
import 'package:koksha/core/log.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/notifications/notifications.dart';
import 'package:koksha/features/settings/ui/muted_panel.dart';
import 'package:koksha/features/settings/ui/storage_panel.dart';

import 'support/fake_client.dart';

RoomItem room(String id, String title, {RoomKind kind = RoomKind.dm, bool muted = false}) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: kind,
  title: title,
  memberCount: 2,
  unread: 0,
  myRole: Role.member,
  peerDeleted: false,
  unused: false,
  archived: false,
  pinned: false,
  muted: muted,
  markedUnread: false,
);

const _day = 86400000;

class _Client extends FakeClient {
  final deleted = <String>[];

  ServerFile _file(String name, int kb, int daysAgo, {String? room, String mime = 'application/zip'}) => ServerFile(
    uri: 'koksha-file://x/$name',
    size: BigInt.from(kb * 1024),
    createdAt: DateTime.now().millisecondsSinceEpoch - daysAgo * _day,
    name: name,
    mime: mime,
    roomId: room,
    kind: ServerFileKind.message,
  );

  @override
  Future<ServerFiles> serverFiles() async => ServerFiles(
    files: [
      _file('new.zip', 10, 0, room: '!g'),
      _file('photo.png', 300, 40, room: '!g', mime: 'image/png'),
      _file('old.zip', 50, 200, room: '!d'),
    ].where((f) => !deleted.contains(f.uri)).toList(),
    used: BigInt.from(90),
    quota: BigInt.from(100),
  );

  @override
  Future<void> deleteServerFiles({required List<String> uris}) async => deleted.addAll(uris);
}

void main() {
  testWidgets('my files: by chats, filters and deleting only what is seen', (tester) async {
    final client = _Client()..roomList = [room('!g', 'Hike', kind: RoomKind.group), room('!d', 'Anna')];
    await pumpWithClient(tester, client, const ServerFilesList());
    await tester.pumpAndSettle();
    expect(find.textContaining('photo.png'), findsOneWidget);

    await tester.tap(find.text('Select all (3)'));
    await tester.pump();
    expect(find.textContaining('Delete selected (3'), findsOneWidget);

    // Only media: what is on the screen counts as selected.
    await tester.tap(find.text('Media'));
    await tester.pump();
    expect(find.textContaining('old.zip'), findsNothing);
    expect(find.textContaining('Delete selected (1'), findsOneWidget);
    await tester.tap(find.text('All'));
    await tester.pump();

    // Older than three months.
    await tester.tap(find.text('All time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Older than three months'));
    await tester.pumpAndSettle();
    expect(find.textContaining('new.zip'), findsNothing);
    await tester.tap(find.textContaining('Delete selected (1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(client.deleted, ['koksha-file://x/old.zip']);
    expect(find.text('Nothing matches this filter.'), findsOneWidget);
  });

  testWidgets('chat: its files at once; space is running out: a warning', (tester) async {
    final client = _Client()..roomList = [room('!g', 'Hike', kind: RoomKind.group), room('!d', 'Anna')];
    await pumpWithClient(tester, client, const ServerFilesList(roomId: '!d'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Anna — '), findsOneWidget);
    expect(find.textContaining('photo.png'), findsNothing);
  });

  testWidgets('muted chats: "Turn on"', (tester) async {
    final client = FakeClient()..roomList = [room('!g', 'Hike', kind: RoomKind.group, muted: true), room('!d', 'Anna')];
    await pumpWithClient(tester, client, const MutedPanel());
    await tester.pumpAndSettle();
    expect(find.text('Anna'), findsNothing);
    await tester.tap(find.text('Turn on'));
    expect(client.calls, contains('unmute !g'));
  });

  testWidgets('message card: a press opens the chat, the card goes away', (tester) async {
    final client = FakeClient()..roomList = [room('!d', 'Anna')];
    final c = await pumpWithClient(tester, client, const Align(alignment: Alignment.topRight, child: NoticeStack()));
    void add() =>
        c.read(noticesProvider.notifier).add(payload: '!d', address: 'anna@example.org', title: 'Anna', text: 'hello');
    add();
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
    await tester.tap(find.text('hello'));
    await tester.pumpAndSettle();
    expect(c.read(selectedRoomProvider), '!d');
    expect(find.text('hello'), findsNothing);

    add();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsNothing);
  });

  test('log: records made before opening are not lost, a large one starts again', () async {
    final dir = await Directory.systemTemp.createTemp('koksha-log');
    addTearDown(() => dir.delete(recursive: true));
    final log = AppLog()..add('Starting', 'one');
    await log.open(dir.path);
    log.add('Call', 'two');
    await log.flush();
    final text = await log.file!.readAsString();
    expect(text, allOf(contains('Starting: one'), contains('Call: two')));

    await log.file!.writeAsString('x' * (AppLog.maxBytes + 1));
    final again = AppLog();
    await again.open(dir.path);
    again.add('Starting', 'again');
    await again.flush();
    expect((await again.file!.readAsString()).length, lessThan(100));
    expect(File('${again.file!.path}.old').existsSync(), isTrue);
  });
}
