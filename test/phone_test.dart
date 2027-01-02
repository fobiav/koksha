import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/app/app_shell.dart';
import 'package:koksha/app/navigation.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/voice_recorder.dart';
import 'package:koksha/features/chats/state/chats_state.dart';
import 'package:koksha/features/chats/state/voice_draft.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:koksha/ui/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_video.dart';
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

/// The phone layout: larger, with gestures instead of a mouse.
Future<ProviderContainer> _phone(
  WidgetTester tester,
  FakeClient client, {
  VoiceRecorder? recorder,
  FakeVideoRecorder? video,
}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  debugPhoneOverride = true;
  // ignore: invalid_use_of_visible_for_testing_member
  addTearDown(() => debugPhoneOverride = null);
  final c = await pumpWithClient(
    tester,
    client,
    const AppBackHost(child: AppShell()),
    session: fakeSession,
    videoRecorder: video,
    overrides: [if (recorder != null) voiceRecorderProvider.overrideWithValue(recorder)],
  );
  tester.view.physicalSize = const Size(400, 850);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Anna'));
  await tester.pumpAndSettle();
  return c;
}

void main() {
  testWidgets('phone: own messages on the right, a tap opens the menu, a long press selects', (tester) async {
    final c = await _phone(
      tester,
      FakeClient()
        ..roomList = [_room]
        ..timelines['!a'] = [
          message('1', 'Anna@example.org', 'Hi there'),
          message('2', fakeSession.address, 'My answer', mine: true),
        ],
    );
    Rect bubble(String text) =>
        tester.getRect(find.ancestor(of: find.text(text, findRichText: true), matching: find.byType(AppBubble)).first);
    expect(bubble('Hi there').left, lessThan(20));
    expect(bubble('My answer').right, greaterThan(380));

    await tester.tapAt(bubble('Hi there').center);
    await tester.pumpAndSettle();
    expect(find.text('Select text'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Select text'), findsNothing);

    await tester.longPressAt(bubble('Hi there').center);
    await tester.pumpAndSettle();
    expect(c.read(messageSelectionProvider('!a')), {'1'});
    await tester.tapAt(bubble('My answer').center);
    await tester.pumpAndSettle();
    expect(c.read(messageSelectionProvider('!a')), {'1', '2'});
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(c.read(messageSelectionProvider('!a')), isEmpty);
    expect(c.read(selectedRoomProvider), '!a');
  });

  testWidgets('the time never lies on the text, however wide it is', (tester) async {
    for (final selectable in [true, false]) {
      // Text is selectable only on a computer.
      debugDefaultTargetPlatformOverride = selectable ? TargetPlatform.windows : TargetPlatform.android;
      for (var width = 150.0; width < 260; width += 1) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildThemeData(tokensFor(AppThemeId.dark)),
            home: Center(
              child: SizedBox(
                width: width,
                child: Material(
                  child: AppBubbleContent(
                    endsWithText: true,
                    meta: const SizedBox(width: 40, height: 12, key: ValueKey('time')),
                    children: [
                      AppRichText(const [AppTextPart('I did not change the app at all')], selectable: selectable),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        final time = tester.getRect(find.byKey(const ValueKey('time')));
        final text = find.byType(selectable ? EditableText : RichText).first;
        final render = tester.renderObject<RenderBox>(text);
        final paragraph = selectable ? tester.state<EditableTextState>(text).renderEditable : render as RenderParagraph;
        const all = TextSelection(baseOffset: 0, extentOffset: 31);
        final boxes = switch (paragraph) {
          final RenderEditable e => e.getBoxesForSelection(all),
          final RenderParagraph p => p.getBoxesForSelection(all),
          _ => const <TextBox>[],
        };
        final at = (paragraph as RenderBox).localToGlobal(Offset.zero);
        expect(boxes, isNotEmpty);
        for (final b in boxes) {
          expect(b.toRect().shift(at).overlaps(time), isFalse, reason: 'width $width, selectable $selectable');
        }
      }
    }
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('phone: the keyboard stays open under the menu of files', (tester) async {
    await _phone(tester, FakeClient()..roomList = [_room]);
    await tester.tap(find.byType(EditableText).last);
    await tester.pumpAndSettle();
    final field = tester.state<EditableTextState>(find.byType(EditableText).last);
    expect(field.widget.focusNode.hasFocus, isTrue);
    await tester.tap(find.byWidgetPredicate((w) => w is AppIconButton && w.icon == AppIcons.attach));
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsOneWidget);
    expect(field.widget.focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsNothing);
    expect(field.widget.focusNode.hasFocus, isTrue);
  });

  testWidgets('phone: a pull to the left replies', (tester) async {
    final c = await _phone(
      tester,
      FakeClient()
        ..roomList = [_room]
        ..timelines['!a'] = [message('1', 'Anna@example.org', 'Hi there')],
    );
    final text = find.text('Hi there', findRichText: true).last;
    await tester.drag(text, const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(c.read(composerProvider('!a')).replyTo, isNull, reason: 'not far enough');
    await tester.drag(text, const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(c.read(composerProvider('!a')).replyTo?.id, '1');
  });

  testWidgets('phone: a voice message is recorded while the button is held', (tester) async {
    final recorder = FakeVoiceRecorder()..file = '/nowhere/voice.m4a';
    // The button of a video message beside it goes while it is held.
    final client = FakeClient()..roomList = [_room];
    final c = await _phone(tester, client, recorder: recorder, video: FakeVideoRecorder());
    final button = tester.getCenter(find.bySemanticsLabel('Record a voice message'));
    AppVoiceStage? stage() => c.read(voiceDraftProvider('!a'))?.stage;
    Future<void> hold(Offset pull, {int ms = 600}) async {
      recorder.log.clear();
      final finger = await tester.startGesture(button);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(Duration(milliseconds: ms));
      expect(stage(), AppVoiceStage.held);
      await finger.moveBy(pull);
      await tester.pump(const Duration(milliseconds: 100));
      await finger.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
    }

    // Released: it waits to be listened to, and is not sent by itself.
    await hold(const Offset(-5, 0));
    expect(recorder.log, ['start', 'stop']);
    expect(stage(), AppVoiceStage.ready);
    await tester.tap(find.byTooltip('Delete the recording'));
    await tester.pump(const Duration(milliseconds: 800));
    expect(stage(), isNull);

    await hold(const Offset(-120, 0));
    expect(recorder.log, ['start', 'cancel']);
    expect(stage(), isNull);

    // Only pressed: told how.
    await hold(Offset.zero, ms: 50);
    expect(recorder.log, ['start', 'cancel']);
    expect(find.text('Hold to record, then listen and send'), findsOneWidget);

    // Pulled up: it goes on by itself until the square or the arrow.
    await hold(const Offset(0, -100));
    expect(recorder.log, ['start']);
    expect(stage(), AppVoiceStage.free);
    await tester.tap(find.byTooltip('Stop and listen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(stage(), AppVoiceStage.ready);
    await tester.tap(find.byTooltip('Send'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(recorder.log, ['start', 'stop']);
    expect(stage(), isNull);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('phone: a chat pulled from the edge closes, a short pull returns it', (tester) async {
    final c = await _phone(tester, FakeClient()..roomList = [_room]);
    await tester.timedDragFrom(const Offset(5, 400), const Offset(90, 0), const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(c.read(selectedRoomProvider), '!a');
    await tester.timedDragFrom(const Offset(5, 400), const Offset(260, 0), const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(c.read(selectedRoomProvider), isNull);
    expect(find.byType(EditableText), findsOneWidget, reason: 'only the search of the list');
  });

  testWidgets('phone: emoji take the place of the keyboard, "Send" comes with the text', (tester) async {
    await _phone(tester, FakeClient()..roomList = [_room]);
    final field = find.byType(EditableText).last;
    bool typing() => tester.widget<EditableText>(field).focusNode.hasFocus;
    expect(typing(), isFalse, reason: 'the keyboard is not opened by itself');
    expect(find.byTooltip('Send'), findsNothing);
    await tester.enterText(field, 'Hello');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Send'), findsOneWidget);
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await tester.pumpAndSettle();
    expect(find.byType(AppEmojiPicker), findsOneWidget);
    expect(typing(), isFalse);
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await tester.pumpAndSettle();
    expect(find.byType(AppEmojiPicker), findsNothing);
    expect(typing(), isTrue);
  });

  testWidgets('"Back" of a phone closes what was opened last, then hides the app', (tester) async {
    final c = await pumpWithClient(
      tester,
      FakeClient()..roomList = [_room],
      const AppBackHost(child: AppShell()),
      session: fakeSession,
    );
    tester.view.physicalSize = const Size(400, 850);
    await tester.pumpAndSettle();
    var hidden = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') hidden++;
      return null;
    });
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Anna'));
    await tester.pumpAndSettle();
    expect(c.read(selectedRoomProvider), '!a');
    await tester.tap(find.byTooltip('Emoji and stickers'));
    await tester.pumpAndSettle();
    expect(find.byType(AppEmojiPicker), findsOneWidget);
    await back();
    expect(find.byType(AppEmojiPicker), findsNothing);
    expect(c.read(selectedRoomProvider), '!a');

    c.read(navigationProvider.notifier).open(AppSection.settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Security'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBackButton), findsWidgets);
    await back();
    expect(find.text('Personalisation'), findsOneWidget, reason: 'the list of sections');
    await back();
    expect(find.byType(AppWindowPanel), findsNothing);

    await back();
    expect(c.read(selectedRoomProvider), isNull);
    expect(hidden, 0);
    await back();
    expect(hidden, 1);
  });

  testWidgets('the app stays clear of the system bars and the keyboard', (tester) async {
    addTearDown(tester.view.reset);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800)
      ..viewPadding = const FakeViewPadding(top: 40, bottom: 24)
      ..padding = const FakeViewPadding(top: 40, bottom: 24);
    late MediaQueryData inside;
    const content = ValueKey('content');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildThemeData(tokensFor(AppThemeId.dark)),
        builder: (_, child) => AppSafeFrame(child: child!),
        home: Builder(
          builder: (context) {
            inside = MediaQuery.of(context);
            return const SizedBox.expand(key: content);
          },
        ),
      ),
    );
    expect(tester.getRect(find.byKey(content)), const Rect.fromLTRB(0, 40, 400, 776));
    expect(inside.size, const Size(400, 736));
    expect(inside.padding, EdgeInsets.zero);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(tester.getRect(find.byKey(content)), const Rect.fromLTRB(0, 40, 400, 500));
  });
}
