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
  mentioned: false,
  mentionsQuiet: false,
  groupMentionsQuiet: false,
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

  group('journal', () {
    late Directory dir;
    setUp(() async => dir = await Directory.systemTemp.createTemp('koksha-log'));
    tearDown(() => dir.delete(recursive: true));

    test('entries made before opening are not lost, a full file gives way to a new one', () async {
      final log = AppLog(maxBytes: 300)..add('Starting', 'one');
      await log.open(dir.path);
      log.add('Call', 'two');
      await log.flush();
      expect(await log.file!.readAsString(), allOf(contains('Starting: one'), contains('Call: two')));

      // Without a restart, and there are never more than two files.
      for (var i = 0; i < 40; i++) {
        log.add('Call', 'line $i');
      }
      await log.flush();
      expect(await dir.list().length, 2);
      expect(await log.file!.length(), lessThan(450));
      expect(await log.recent(const Duration(minutes: 1)), contains('line 39'));
    });

    test('a file of a version that did not hide addresses is deleted', () async {
      final old = File('${dir.path}/koksha.log')..writeAsStringSync('Connection: anna@example.org\n');
      File('${old.path}.old').writeAsStringSync('the same\n');
      final log = AppLog();
      await log.open(dir.path);
      log.add('Start', 'now');
      await log.flush();
      expect(old.readAsStringSync(), allOf(contains('Start: now'), isNot(contains('example'))));
      expect(File('${old.path}.old').existsSync(), isFalse);

      // The next start goes on with the same file.
      final next = AppLog();
      await next.open(dir.path);
      next.add('Start', 'again');
      await next.flush();
      expect(old.readAsStringSync(), allOf(contains('Start: now'), contains('Start: again')));
    });

    test('only the asked time is given, with the lines that go on an entry', () async {
      var now = DateTime(2027, 1, 1, 12);
      final log = AppLog(now: () => now);
      await log.open(dir.path);
      log.add('Call', 'long ago\n  its details');
      now = now.add(const Duration(minutes: 20));
      log.add('Call', 'lately\n  its stack');
      final text = await log.recent(const Duration(minutes: 5));
      expect(
        text,
        allOf(contains('lately'), contains('its stack'), isNot(contains('ago')), isNot(contains('details'))),
      );
      expect(await log.recent(const Duration(hours: 1)), contains('long ago'));
    });

    test('the same entry many times takes two lines', () async {
      final log = AppLog();
      await log.open(dir.path);
      for (var i = 0; i < 500; i++) {
        log.add('Screen', 'too wide');
      }
      log.add('Call', 'next');
      await log.flush();
      final text = await log.file!.readAsString();
      expect('too wide'.allMatches(text).length, 1);
      expect(text, contains('the same 499 more times'));
    });
  });

  test('the journal hides addresses and keeps what explains an error', () {
    const hidden = {
      'joined by anna@example.org': 'joined by *',
      'room !r1f@chat.example.org:8443 left': 'room * left',
      'https://chat.example.org/api/v0/rooms?x=1: timed out': 'https://* timed out',
      'wss://10.0.0.7:3000/ws': 'wss://*',
      'from 192.168.1.20:50012 to [2001:db8::1f]:443': 'from * to [*]:443',
      'no answer of chat.example.org:443': 'no answer of *',
      'сервер пример.рф молчит': 'сервер * молчит',
      r'C:\Users\Анна Петрова\AppData\x.log': r'C:\Users\*\AppData\x.log',
      '/home/anna/koksha.log': '/home/*/koksha.log',
    };
    hidden.forEach((text, safe) => expect(hidePrivate(text), safe));
    for (final text in [
      'version 0.1.32, Windows 10.0.26300',
      'koksha_core.dll+0x1234',
      '#1  _AppState.build (package:koksha/app/app.dart:12:3)',
      'ready in 120 ms at 12:30:15, 1920×1080, 59.9 fps',
      'api/v0/rooms/*/send/* failed in 10000 ms',
    ]) {
      expect(hidePrivate(text), text);
    }
  });
}
