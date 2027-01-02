import 'dart:io';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_root.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/core/media/sound_track.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/storage/file_cache.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:koksha/features/chats/state/playback.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_sound.dart';
import 'support/fake_windows.dart';

RoomItem _room(String id, String title) => RoomItem(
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

TimelineItem _sound(String id, String name, {int? ttl}) => message(
  id,
  'anna@example.org',
  '',
  seq: int.parse(id),
  ttl: ttl,
  attachments: [
    Attachment(uri: id, name: name, mime: 'audio/mp4', size: BigInt.from(2048), key: 'k', sha256: 'sha$id'),
  ],
);

Future<(ProviderContainer, FakeTracks, FakeClient)> _start(WidgetTester tester, {bool title = true}) async {
  final tracks = FakeTracks();
  final frame = FakeFrame();
  final client = FakeClient()
    ..roomList = [_room('!a', 'Anna'), _room('!b', 'Bob')]
    ..timelines['!a'] = [
      _sound('1', 'voice_1.m4a'),
      _sound('2', 'song.m4a'),
      _sound('3', 'voice_closed.m4a', ttl: 10),
      _sound('4', 'voice_4.m4a'),
    ];
  final c = await pumpWithClient(
    tester,
    client,
    const AppShell(),
    session: fakeSession,
    app: (screen) => AppRoot(
      frame: title ? frame : null,
      home: Material(type: MaterialType.transparency, child: screen),
    ),
    overrides: [
      mainWindowFrameProvider.overrideWithValue(title ? frame : null),
      soundTrackProvider.overrideWithValue(tracks.open),
      attachmentFileProvider.overrideWithValue((a) async => File(a.name)),
      namedFileProvider.overrideWithValue((a) async => File(a.name)),
    ],
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Anna'));
  await tester.pumpAndSettle();
  return (c, tracks, client);
}

/// The button of the first voice message: the timeline is built from the bottom.
final _play = find.descendant(of: find.byType(AppVoiceMessage).last, matching: find.byTooltip('Play'));

void main() {
  testWidgets('the player in the title bar goes on in another chat', (tester) async {
    final (c, tracks, _) = await _start(tester);
    final bar = find.byType(AppTitlePlayer);
    expect(bar, findsNothing);
    final first = tester.getTopLeft(find.byType(AppVoiceMessage).first);
    await tester.tap(_play);
    await tester.pumpAndSettle();
    expect(tracks.now.path, 'voice_1.m4a');
    expect(tracks.now.log.last, 'play');
    expect(bar, findsOneWidget);
    expect(tester.getTopLeft(find.byType(AppVoiceMessage).first), first, reason: 'nothing below moves');
    expect(tester.getCenter(bar).dx, 640, reason: 'in the middle of the window');
    Finder inBar(Finder f) => find.descendant(of: bar, matching: f);

    tracks.now.heard(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(inBar(find.text('0:07 / 0:20')), findsOneWidget);
    expect(inBar(find.text('anna')), findsOneWidget);

    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();
    expect(c.read(selectedRoomProvider), '!b');
    expect(tracks.now.log, isNot(contains('close')));
    await tester.tap(inBar(find.byTooltip('Pause')));
    await tester.pumpAndSettle();
    expect(tracks.now.log.last, 'pause');
    await tester.tap(inBar(find.byTooltip('Speed')));
    await tester.pumpAndSettle();
    expect(inBar(find.text('1.5×')), findsOneWidget);
    expect(tracks.now.log, contains('speed 1.5'));

    // The line under the player winds.
    await tester.tapAt(tester.getRect(bar).bottomCenter - const Offset(0, 2));
    await tester.pumpAndSettle();
    expect(tracks.now.log, contains('seek 10'));

    await tester.tap(inBar(find.byTooltip('Sound')));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(AppSlider)), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(tracks.now.log.where((e) => e.startsWith('volume 0.')), isNotEmpty);
    await tester.tapAt(const Offset(900, 600));
    await tester.pumpAndSettle();
    expect(find.byType(AppSlider), findsNothing);

    await tester.tap(inBar(find.text('anna')));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(c.read(selectedRoomProvider), '!a');
    await tester.tap(inBar(find.byTooltip('Close')));
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(tracks.now.log.last, 'close');
  });

  testWidgets('one after another: voice messages, without closed ones and songs', (tester) async {
    final (c, tracks, client) = await _start(tester);
    await tester.tap(_play);
    await tester.pumpAndSettle();
    tracks.now.end();
    await tester.pumpAndSettle();
    expect(tracks.now.path, 'voice_4.m4a');
    expect(tracks.all.first.log.last, 'close');

    // From the very beginning "Previous" goes back.
    await c.read(playbackProvider.notifier).previous();
    expect(tracks.now.path, 'voice_1.m4a');
    tracks.now.heard(const Duration(seconds: 5));
    await c.read(playbackProvider.notifier).previous();
    expect(tracks.now.log.last, 'seek 0');

    // A deleted message is not heard any more.
    client.push(const ClientUpdate(muted: false, kind: UpdateKind.messageDeleted, roomId: '!a', body: '1', users: []));
    await tester.pumpAndSettle();
    expect(c.read(playbackProvider), isNull);
    expect(tracks.now.log.last, 'close');

    // A song is the only one of its kind: after it there is nothing.
    await tester.tap(find.descendant(of: find.byType(AppAudioPlayer), matching: find.byTooltip('Play')));
    await tester.pumpAndSettle();
    expect(tracks.now.path, 'song.m4a');
    expect(find.byTooltip('Speed'), findsNothing);
    tracks.now.end();
    await tester.pumpAndSettle();
    expect(c.read(playbackProvider), isNull);
  });

  testWidgets('without a title bar of the app it is under the header', (tester) async {
    final (_, tracks, _) = await _start(tester, title: false);
    await tester.tap(_play);
    await tester.pumpAndSettle();
    expect(find.byType(AppPlaybackBar), findsOneWidget);
    expect(tester.getSize(find.byType(AppPlaybackBar)).height, 48);
    await tester.tap(find.descendant(of: find.byType(AppPlaybackBar), matching: find.byTooltip('Pause')));
    await tester.pumpAndSettle();
    expect(tracks.now.log.last, 'pause');
  });
}
