import 'dart:io';
import 'dart:math';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/media/sound_focus.dart';
import 'package:koksha/core/media/video.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/storage/file_cache.dart';
import 'package:koksha/core/video_recorder.dart';
import 'package:koksha/features/chats/state/playback.dart';
import 'package:koksha/features/chats/ui/shared_media.dart';
import 'package:koksha/features/chats/ui/spoken_row.dart';
import 'package:koksha/features/chats/ui/video_note.dart';
import 'package:koksha/features/chats/ui/video_note_stage.dart';
import 'package:koksha/ui/kit/kit.dart';

import 'support/fake_client.dart';
import 'support/fake_engine.dart';
import 'support/fake_video.dart';
import 'support/fake_voice.dart';

RoomItem _room(String id, String title, [RoomKind kind = RoomKind.dm]) => RoomItem(
  canInvite: true,
  canCreateChannels: true,
  proposals: 0,
  roomId: id,
  kind: kind,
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

/// Time for what is done outside of the test: pictures are decoded there.
Future<void> _wait(WidgetTester tester, [int times = 8]) async {
  for (var i = 0; i < times; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<(ProviderContainer, FakeClient)> _start(
  WidgetTester tester, {
  required FakeVideo video,
  FakeVideoRecorder? recorder,
  bool group = false,
  Size? size,
}) async {
  final client = FakeClient()
    ..roomList = [_room('!a', 'Anna', group ? RoomKind.group : RoomKind.dm), _room('!b', 'Bob')]
    ..timelines['!a'] = [
      message(
        '1',
        'anna@example.org',
        '',
        seq: 1,
        attachments: [
          Attachment(
            uri: '1',
            name: 'video_message_1.mp4',
            mime: 'video/mp4',
            size: BigInt.from(2048),
            key: 'k',
            sha256: 'sha1',
          ),
        ],
      ),
      message(
        '2',
        'anna@example.org',
        '',
        seq: 2,
        attachments: [
          Attachment(
            uri: '2',
            name: 'voice_2.m4a',
            mime: 'audio/mp4',
            size: BigInt.from(2048),
            key: 'k',
            sha256: 'sha2',
          ),
        ],
      ),
    ];
  final c = await pumpWithClient(
    tester,
    client,
    const AppShell(),
    session: fakeSession,
    videoRecorder: recorder,
    overrides: [
      videoBackendProvider.overrideWithValue(video),
      cameraPreviewProvider.overrideWithValue(FakeCameraPreview.new),
      mediaDevicesProvider.overrideWith((_) => Stream.value(const [])),
      attachmentFileProvider.overrideWithValue((a) async => File(a.name)),
      namedFileProvider.overrideWithValue((a) async => File(a.name)),
    ],
  );
  if (size != null) tester.view.physicalSize = size;
  await tester.pumpAndSettle();
  await tester.tap(find.text('Anna'));
  await _wait(tester);
  return (c, client);
}

void main() {
  test('the way around a square has no jumps and comes back to its beginning', () {
    const side = 240.0;
    Offset at(double angle, double radius) =>
        const Offset(side / 2, side / 2) + Offset(sin(angle), -cos(angle)) * radius;
    expect(SquareEdge.place(at(0, 100), side), closeTo(0, 1e-9));
    expect(SquareEdge.place(at(pi / 2, 30), side), closeTo(0.25, 1e-9));
    expect(SquareEdge.place(at(pi, 300), side), closeTo(0.5, 1e-9));
    expect(SquareEdge.place(const Offset(125, 118), side), isNull, reason: 'too near the centre');
    for (final radius in [40.0, 120.0, 400.0]) {
      var last = SquareEdge.place(at(0, radius), side)!;
      for (var i = 1; i <= 360; i++) {
        final next = SquareEdge.place(at(i * pi / 180, radius), side)!;
        expect(SquareEdge.between(last, next), lessThan(0.006), reason: '$i degrees');
        last = next;
      }
      expect(SquareEdge.between(last, 0), lessThan(1e-6));
    }
  });

  test('whatever starts to play stops the one before it, a recording stops all', () {
    final focus = SoundFocus();
    final log = <String>[];
    final a = Object(), b = Object();
    focus
      ..take(a, () => log.add('a'))
      ..take(a, () => log.add('a'))
      ..take(b, () => log.add('b'));
    expect(log, ['a']);
    focus
      ..leave(a)
      ..hush()
      ..hush();
    expect(log, ['a', 'b']);
  });

  test('a phone asks for the microphone, records by itself and leaves nothing of a failure', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final log = <String>[];
    String? path;
    final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    const record = MethodChannel('koksha/record'), folders = MethodChannel('plugins.flutter.io/path_provider');
    messenger
      ..setMockMethodCallHandler(folders, (_) async => dir.path)
      ..setMockMethodCallHandler(record, (call) async {
        log.add(call.method);
        if (call.method == 'stop') throw PlatformException(code: 'record');
        path = (call.arguments as Map)['path'] as String;
        File(path!).writeAsStringSync('');
        return null;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(folders, null)
        ..setMockMethodCallHandler(record, null);
    });
    final voice = FakeVoiceRecorder()..granted = false;
    final recorder = PhoneVideoRecorder(voice);
    final camera = FakeCameraPreview();
    await camera.start('front');
    await expectLater(recorder.start(camera, microphone: ''), throwsStateError);
    expect(log, isEmpty);
    voice.granted = true;
    await recorder.start(camera, microphone: '');
    expect(isVideoNoteName(path!.split(Platform.pathSeparator).last), isTrue);
    await expectLater(recorder.cancel(), throwsA(isA<PlatformException>()));
    expect(log, ['start', 'stop']);
    expect(File(path!).existsSync(), isFalse);
  });

  testWidgets('a video message plays in its place and goes to the corner with another chat', (tester) async {
    final video = FakeVideo(length: 600);
    final (c, _) = await _start(tester, video: video);
    final note = find.byType(VideoNoteSquare);
    expect(note, findsOneWidget);
    expect(find.text('1:00'), findsOneWidget, reason: 'the length before it is played');
    expect(find.ancestor(of: note, matching: find.byType(AppBubble)), findsNothing);
    expect(video.last.closed, isTrue, reason: 'only the first frame was read');

    expect(tester.getSize(note).height, 248);
    await tester.tap(note);
    await _wait(tester);
    expect(tester.getSize(note).height, 408, reason: 'larger while it is open');
    expect(c.read(playbackProvider)?.playing, isTrue);
    expect(c.read(playbackProvider)?.video, isNotNull);
    Finder corner() => find.descendant(of: find.byType(VideoNoteCorner), matching: find.byType(AppSquareVideo));
    expect(corner(), findsNothing, reason: 'it is seen in the chat');

    await tester.tap(find.text('Bob'));
    await _wait(tester);
    expect(corner(), findsOneWidget);
    expect(tester.getSize(corner()), const Size.square(200));
    expect(tester.getBottomRight(corner()), const Offset(1280 - 16, 900 - 80));
    expect(c.read(playbackProvider)?.playing, isTrue);

    await tester.tap(corner());
    await _wait(tester);
    expect(c.read(selectedRoomProvider), '!a');
    expect(corner(), findsNothing);

    await tester.tap(note);
    await _wait(tester);
    expect(c.read(playbackProvider)?.playing, isFalse);
    expect(tester.getSize(note).height, 408, reason: 'a pause does not change it');
    await tester.tap(find.byTooltip('Close').last);
    await _wait(tester);
    expect(video.last.closed, isTrue);
    expect(tester.getSize(note).height, 248);
  });

  for (final group in [false, true]) {
    testWidgets('phone: it takes the whole width in one motion, ${group ? 'group' : 'direct chat'}', (tester) async {
      debugPhoneOverride = true;
      addTearDown(() => debugPhoneOverride = null);
      final video = FakeVideo(length: 600);
      await _start(tester, video: video, group: group, size: const Size(412, 850));
      final note = find.descendant(of: find.byType(VideoNoteSquare), matching: find.byType(AppSquareVideo));
      expect(tester.getSize(note).width, 200);
      expect(tester.getTopLeft(note).dx, group ? 50 : 8);
      expect(find.byTooltip('To text'), findsOneWidget);
      await tester.tap(note);
      var side = 200.0, left = tester.getTopLeft(note).dx;
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
        await tester.pump(const Duration(milliseconds: 16));
        final now = tester.getRect(note);
        expect(
          find.descendant(of: find.byType(VideoNoteCorner), matching: find.byType(AppSquareVideo)),
          findsNothing,
          reason: 'frame $i',
        );
        expect(now.width, greaterThanOrEqualTo(side));
        expect(now.width - side, lessThan(60), reason: 'no jump');
        expect(now.left, lessThanOrEqualTo(left));
        side = now.width;
        left = now.left;
      }
      expect((left, side), (8, 396));
      final name = find.descendant(of: find.byType(VideoNoteView), matching: find.byType(AppSenderName));
      expect(name, group ? findsOneWidget : findsNothing, reason: 'in one line with the buttons');
      // Low: all of it with its buttons is still seen.
      tester.view.physicalSize = const Size(412, 420);
      await _wait(tester);
      final low = tester.getRect(note);
      expect(low.width, lessThan(396));
      expect(tester.getTopLeft(find.byTooltip('Close').last).dy, lessThan(low.top));
      tester.view.physicalSize = const Size(412, 850);
      await _wait(tester);
      await tester.tap(find.byTooltip('Close').last);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = tester.getSize(note).width;
        expect(now, lessThanOrEqualTo(side));
        side = now;
      }
      expect(side, 200);
      await tester.pumpAndSettle();
    });
  }

  testWidgets('a drag from the edge winds a video message, wherever the mouse goes', (tester) async {
    final video = FakeVideo(length: 600);
    final (c, _) = await _start(tester, video: video);
    final square = find.byType(AppSquareVideo);
    await tester.tap(square);
    await _wait(tester, 12);
    await c.read(playbackProvider.notifier).pause();
    await _wait(tester);
    Duration now() => c.read(playbackProvider)!.video!.position;

    // The middle of the right side is a quarter of the way.
    final box = tester.getTopLeft(square) + const Offset(0, 4) & const Size.square(400);
    final mouse = await tester.startGesture(box.centerRight - const Offset(8, 0), kind: PointerDeviceKind.mouse);
    await _wait(tester, 10);
    expect(now().inMilliseconds, closeTo(15000, 400));
    // Around the centre, far inside and far outside.
    await mouse.moveTo(box.center + const Offset(40, 40));
    await mouse.moveTo(box.center + const Offset(0, 300));
    await _wait(tester, 10);
    expect(now().inMilliseconds, closeTo(30000, 400));
    // Past the end it stays at the end.
    await mouse.moveTo(box.center + const Offset(-300, 0));
    await mouse.moveTo(box.center + const Offset(0, -300));
    await mouse.moveTo(box.center + const Offset(100, -300));
    await _wait(tester, 10);
    await mouse.up();
    await _wait(tester);
    expect(now().inMilliseconds, greaterThan(59900));
    expect(c.read(playbackProvider)?.playing, isFalse, reason: 'a drag is not a press');
    c.read(playbackProvider.notifier).close();
    await _wait(tester);
  });

  testWidgets('a video message is recorded, watched and sent', (tester) async {
    final video = FakeVideo(length: 20);
    final recorder = FakeVideoRecorder();
    final (_, client) = await _start(tester, video: video, recorder: recorder);
    final stage = find.byType(VideoNoteStage);
    await tester.tap(find.byTooltip('Record a video message'));
    await _wait(tester);
    expect(stage, findsOneWidget);
    expect(find.text('Nothing is being recorded yet'), findsOneWidget);
    expect(recorder.log, isEmpty);

    // The choice of the camera stays within the square.
    final cameras = tester.getRect(find.byType(AppSelect<String>));
    final square = tester.getRect(find.descendant(of: stage, matching: find.byType(AppSquareVideo)));
    expect(cameras.right, lessThanOrEqualTo(square.right));
    expect(cameras.width, greaterThan(100));

    await tester.tap(find.byTooltip('Start recording'));
    await _wait(tester);
    expect(find.text('Recording'), findsOneWidget);
    expect(find.text('0:00 / 1:00'), findsOneWidget);
    await tester.tap(find.byTooltip('Stop'));
    await _wait(tester);
    expect(recorder.log, ['start', 'stop']);
    expect(find.text('0:00 / 0:02'), findsOneWidget);

    await tester.tap(find.byTooltip('Record again'));
    await _wait(tester);
    await tester.tap(find.byTooltip('Start recording'));
    await _wait(tester);
    await tester.tap(find.byTooltip('Stop'));
    await _wait(tester);
    await tester.tap(find.descendant(of: stage, matching: find.byTooltip('Send')));
    await _wait(tester);
    expect(stage, findsNothing);
    expect(client.calls, containsAllInOrder(['upload video_message_1.mp4', 'send !a  files=1']));
  });

  testWidgets('on a phone the other side of the camera is one press away', (tester) async {
    debugPhoneOverride = true;
    addTearDown(() => debugPhoneOverride = null);
    await _start(tester, video: FakeVideo(), recorder: FakeVideoRecorder());
    await tester.tap(find.byTooltip('Record a video message'));
    await _wait(tester);
    expect(find.textContaining('turned'), findsNothing);
    await tester.tap(find.byTooltip('Front or back camera'));
    await _wait(tester);
    expect(find.textContaining('turned'), findsOneWidget);
    await tester.tap(find.byTooltip('Close').last);
    await _wait(tester);
    expect(find.byType(VideoNoteStage), findsNothing);
  });

  testWidgets('Esc leaves nothing of a recording, a camera that fails is told about', (tester) async {
    final recorder = FakeVideoRecorder();
    final (_, client) = await _start(tester, video: FakeVideo(), recorder: recorder);
    await tester.tap(find.byTooltip('Record a video message'));
    await _wait(tester);
    await tester.tap(find.byTooltip('Start recording'));
    await _wait(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _wait(tester);
    expect(find.byType(VideoNoteStage), findsNothing);
    expect(recorder.log, ['start', 'cancel']);

    recorder.error = StateError('no camera');
    await tester.tap(find.byTooltip('Record a video message'));
    await _wait(tester);
    await tester.tap(find.byTooltip('Start recording'));
    await _wait(tester);
    expect(find.textContaining('Could not record the video'), findsOneWidget);
    expect(client.calls.where((c) => c.startsWith('send')), isEmpty);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('voice and video messages have a tab of their own, a video opens large there', (tester) async {
    final (c, _) = await _start(tester, video: FakeVideo(length: 600));
    await tester.tap(find.byTooltip('More').first);
    await _wait(tester);
    await tester.tap(find.text('Profile'));
    await _wait(tester);
    final tab = find.byType(SharedMedia);
    expect(
      find.descendant(of: tab, matching: find.text('Nothing here yet')),
      findsOneWidget,
      reason: 'not in "Media"',
    );
    await tester.tap(find.descendant(of: tab, matching: find.text('Voice')));
    await _wait(tester);
    final rows = find.byType(SpokenRow);
    expect(rows, findsNWidgets(2));
    final large = find.descendant(of: tab, matching: find.byType(AppSquareVideo));
    expect(large, findsNothing);
    final mark = find.descendant(of: tab, matching: find.byType(AppPlayMark)).last;
    await tester.ensureVisible(mark);
    await tester.tap(mark);
    await _wait(tester, 10);
    expect(tester.widget<AppSquareVideo>(large).side, 320);
    expect(c.read(playbackProvider)?.playing, isTrue);
    await tester.tap(find.descendant(of: rows.last, matching: find.byTooltip('To the message')));
    await _wait(tester);
    expect(tab, findsNothing);
    c.read(playbackProvider.notifier).close();
    await _wait(tester);
  });
}
