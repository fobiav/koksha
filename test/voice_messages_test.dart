import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/core/errors.dart';
import 'package:koksha/core/media/sound_track.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/speech.dart';
import 'package:koksha/core/storage/file_cache.dart';
import 'package:koksha/core/voice_recorder.dart';
import 'package:koksha/features/chats/state/voice_draft.dart';
import 'package:koksha/features/settings/ui/voice_messages_panel.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_sound.dart';
import 'support/fake_voice.dart';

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
  unused: false,
  archived: false,
  pinned: false,
  muted: false,
  markedUnread: false,
  mentioned: false,
  mentionsQuiet: false,
  groupMentionsQuiet: false,
);

Attachment _voice(String id) =>
    Attachment(uri: id, name: 'voice_$id.m4a', mime: 'audio/mp4', size: BigInt.from(2048), key: 'k', sha256: id);

Future<ProviderContainer> _chat(
  WidgetTester tester, {
  VoiceRecorder? recorder,
  FakeSpeech? speech,
  FakeTracks? tracks,
  List<String> voices = const [],
  bool atOnce = false,
}) async {
  final c = await pumpWithClient(
    tester,
    FakeClient()
      ..roomList = [_room]
      ..timelines['!a'] = [
        for (final v in voices) message(v, 'Anna@example.org', '', attachments: [_voice(v)]),
      ],
    const AppShell(),
    session: fakeSession,
    speech: speech,
    overrides: [
      if (tracks != null) soundTrackProvider.overrideWithValue(tracks.open),
      if (recorder != null) voiceRecorderProvider.overrideWithValue(recorder),
      dataDirProvider.overrideWith((_) async => '/nowhere'),
      attachmentFileProvider.overrideWithValue((a) async => File(a.name)),
      if (atOnce)
        settingsBackendProvider.overrideWithValue(
          MemorySettingsBackend({showVoiceTextSetting.key: showVoiceTextSetting.encode(true)}),
        ),
    ],
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Anna'));
  await tester.pumpAndSettle();
  return c;
}

void main() {
  final record = find.byTooltip('Record a voice message');

  testWidgets('on a computer a press records, the keys send and cancel', (tester) async {
    final recorder = FakeVoiceRecorder()..file = '/nowhere/voice.m4a';
    final c = await _chat(tester, recorder: recorder);

    Future<void> press(LogicalKeyboardKey key) async {
      recorder.log.clear();
      await tester.tap(record);
      await tester.pump(const Duration(milliseconds: 100));
      expect(c.read(voiceDraftProvider('!a'))?.stage, AppVoiceStage.free);
      await tester.sendKeyEvent(key);
      await tester.pump(const Duration(milliseconds: 100));
      expect(c.read(voiceDraftProvider('!a')), isNull);
      await tester.pump(const Duration(milliseconds: 800));
    }

    await press(LogicalKeyboardKey.escape);
    expect(recorder.log, ['start', 'cancel']);
    await press(LogicalKeyboardKey.enter);
    expect(recorder.log, ['start', 'stop']);
    await tester.pumpAndSettle();
  });

  testWidgets('a recorded message is listened to, wound and sent', (tester) async {
    final recorder = FakeVoiceRecorder()..file = '/nowhere/voice.m4a';
    final tracks = FakeTracks();
    final c = await _chat(tester, recorder: recorder, tracks: tracks);
    VoiceDraft draft() => c.read(voiceDraftProvider('!a'))!;
    await tester.tap(record);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Stop and listen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Play'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(draft().playing, isTrue);
    expect(tracks.now.log, ['play']);
    tracks.now.heard(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('0:02'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(draft().playing, isFalse);
    await tester.tap(find.byTooltip('Play'));
    await tester.pump();
    tracks.now.end();
    await tester.pump();
    expect((draft().playing, draft().position), (false, Duration.zero));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 100));
    expect(c.read(voiceDraftProvider('!a')), isNull);
    expect(tracks.now.log.last, 'close');
    await tester.pumpAndSettle();
  });

  testWidgets('with a text the button sends', (tester) async {
    await _chat(tester, recorder: FakeVoiceRecorder());
    expect(find.byTooltip('Send'), findsNothing);
    await tester.enterText(find.byType(EditableText).last, 'Hi');
    await tester.pump();
    expect(record, findsNothing);
    expect(find.byTooltip('Send'), findsOneWidget);
  });

  testWidgets('a microphone that is not there is told about', (tester) async {
    await _chat(tester, recorder: FakeVoiceRecorder()..granted = false);
    await tester.tap(record);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(record, findsOneWidget);
    expect(find.textContaining('The microphone does not work'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('the text comes after the model and is hidden again', (tester) async {
    final speech = FakeSpeech();
    await _chat(tester, speech: speech, voices: ['1']);
    expect(find.text('0:14'), findsOneWidget);
    await tester.tap(find.text('To text'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Downloading speech recognition, 20 MB of 40 MB'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('See you at seven'), findsOneWidget);
    await tester.tap(find.text('Hide'));
    await tester.pumpAndSettle();
    expect(find.text('See you at seven'), findsNothing);
    // Once recognised, it is there.
    await tester.tap(find.text('To text'));
    await tester.pumpAndSettle();
    expect(find.text('See you at seven'), findsOneWidget);
    expect(speech.log, ['download', 'text en']);
  });

  testWidgets('no connection: told, and the next press tries again', (tester) async {
    final speech = FakeSpeech()
      ..downloads = const [
        SpeechDownload(
          done: 0,
          ready: false,
          error: CoreError(kind: CoreErrorKind.network, message: ''),
        ),
      ];
    await _chat(tester, speech: speech, voices: ['1']);
    await tester.tap(find.text('To text'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(find.textContaining('was not downloaded'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    speech.downloads = const [SpeechDownload(done: 0, ready: true)];
    await tester.tap(find.text('To text'));
    await tester.pumpAndSettle();
    expect(find.text('See you at seven'), findsOneWidget);
  });

  testWidgets('at once: every message is read, the model is downloaded once', (tester) async {
    final speech = FakeSpeech();
    await _chat(tester, speech: speech, voices: ['1', '2'], atOnce: true);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('See you at seven'), findsNWidgets(2));
    expect(speech.log.where((e) => e == 'download'), hasLength(1));
    // Hidden by hand, it stays hidden.
    await tester.tap(find.text('Hide').first);
    await tester.pumpAndSettle();
    expect(find.text('See you at seven'), findsOneWidget);
  });

  testWidgets('settings: the model is deleted', (tester) async {
    final speech = FakeSpeech()..here = true;
    await pumpWithClient(
      tester,
      FakeClient(),
      const Material(child: VoiceMessagesPanel()),
      speech: speech,
      overrides: [dataDirProvider.overrideWith((_) async => '/nowhere')],
    );
    await tester.pumpAndSettle();
    expect(find.text('Downloaded, 40 MB.'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(speech.log, ['remove']);
    expect(find.textContaining('Not downloaded'), findsOneWidget);
  });
}
