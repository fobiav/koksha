import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/core/calls/screen_overlay.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/messaging/presence.dart';
import 'package:koksha/core/settings/hotkey.dart';
import 'package:koksha/core/settings/setting.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/core/sound/sounds.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:koksha/features/settings/ui/hotkey_row.dart';
import 'package:koksha/features/settings/ui/settings_list.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_client.dart';
import 'support/fake_engine.dart';
import 'support/fake_microphone.dart';
import 'support/fake_windows.dart';

const _me = 'me@example.org';
const _bob = 'bob@example.org';
final _bobs = screenBoard('$_bob|B');

HotkeySetting _tool(DrawTool t) => hotkeySettings['hotkeys.draw.${t.name}']!;

Hotkey _key(PhysicalKeyboardKey k, HotkeyMode mode, {bool ctrl = false}) =>
    Hotkey(key: k.usbHidUsage, label: 'x', ctrl: ctrl, mode: mode);

/// A call where Bob shares his screen; [sharing]: so do I.
Future<(ProviderContainer, FakeOverlay)> _call(WidgetTester tester, {bool sharing = false}) async {
  final call = CallInfo(
    roomId: '!r',
    callId: 'c1',
    startedAt: 1,
    startedBy: _me,
    members: const [CallMemberInfo(muted: false, user: _me, name: 'me', deviceId: 'A', joinedAt: 10, me: true)],
  );
  final client = FakeClient()
    ..onJoin = (_) => JoinedCall(call: call, url: 'wss://lk', livekitRoom: 'k', token: 't', identity: '$_me|A');
  final engine = FakeEngine()
    ..people = [
      EngineParticipant(identity: '$_me|A', local: true, screenOn: sharing),
      const EngineParticipant(identity: '$_bob|B', screenOn: true, watching: true),
    ];
  final overlay = FakeOverlay();
  final c = await pumpWithClient(
    tester,
    client,
    Consumer(
      builder: (_, ref, _) {
        ref
          ..watch(hotkeysProvider)
          ..watch(activeCallProvider)
          ..watch(screenPenProvider);
        return AppTextField(controller: TextEditingController(), label: 'field');
      },
    ),
    overrides: [
      callEngineFactoryProvider.overrideWithValue(() => engine),
      microphoneProvider.overrideWithValue(FakeMicrophone()),
      callCipherProvider.overrideWithValue(FakeCipher()),
      soundPlayerProvider.overrideWithValue(FakeSounds()),
      windowBackendProvider.overrideWithValue(FakeWindows()),
      screenOverlayProvider.overrideWithValue(overlay),
    ],
  );
  final ctl = c.read(activeCallProvider.notifier);
  unawaited(ctl.join('!r'));
  await tester.pump(const Duration(seconds: 1));
  if (sharing) unawaited(ctl.startScreenShare(const ScreenSource(id: '1', name: 'Screen', window: false)));
  await tester.pump(const Duration(milliseconds: 100));
  engine.changesForTest();
  await tester.pump();
  return (c, overlay);
}

void main() {
  test('a hotkey is stored and read back', () {
    const k = Hotkey(key: 0x00070013, label: ':', ctrl: true, shift: true, mode: HotkeyMode.hold);
    final back = Hotkey.decode(k.encode())!;
    expect(back.sameKeys(k), isTrue);
    expect((back.label, back.mode, back.text), (':', HotkeyMode.hold, 'Ctrl + Shift + :'));
    expect(Hotkey.decode(const Hotkey(mode: HotkeyMode.hold).encode())!.assigned, isFalse);
  });

  testWidgets('a held tool works until the key is released, a switched one until the next press', (tester) async {
    final (c, _) = await _call(tester);
    c.read(drawTargetsProvider.notifier).offer(tester, _bobs);
    c.read(settingsProvider.notifier)
      ..set(_tool(DrawTool.arrow), _key(PhysicalKeyboardKey.keyA, HotkeyMode.hold))
      ..set(_tool(DrawTool.laser), _key(PhysicalKeyboardKey.keyL, HotkeyMode.toggle));
    DrawingState now() => c.read(drawingProvider);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    expect((now().drawingOn, now().brush.tool), (_bobs, DrawTool.arrow));
    // The line in progress is finished before everything returns.
    final mouse = await tester.startGesture(const Offset(600, 600));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    await tester.pump();
    expect((now().drawingOn, now().brush.tool), (_bobs, DrawTool.arrow));
    await mouse.up();
    await tester.pump();
    await tester.pump();
    expect((now().drawingOn, now().brush.tool), (null, DrawTool.pen));

    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    expect((now().drawingOn, now().brush.tool), (_bobs, DrawTool.laser));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.pump();
    await tester.pump();
    expect((now().drawingOn, now().brush.tool), (null, DrawTool.pen));
  });

  testWidgets('a plain letter does not work while typing, a combination does', (tester) async {
    final (c, _) = await _call(tester);
    c.read(drawTargetsProvider.notifier).offer(tester, _bobs);
    c.read(settingsProvider.notifier)
      ..set(_tool(DrawTool.arrow), _key(PhysicalKeyboardKey.keyA, HotkeyMode.toggle))
      ..set(hotkeySettings['hotkeys.draw']!, _key(PhysicalKeyboardKey.keyD, HotkeyMode.toggle, ctrl: true));
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    expect(c.read(drawingProvider).drawingOn, isNull);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    expect(c.read(drawingProvider).drawingOn, _bobs);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    expect(c.read(drawingProvider).drawingOn, isNull);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  });

  testWidgets('above other programs: drawing on my screen while the key is held', (tester) async {
    final (c, overlay) = await _call(tester, sharing: true);
    c.read(settingsProvider.notifier).set(_tool(DrawTool.arrow), _key(PhysicalKeyboardKey.f8, HotkeyMode.hold));
    overlay.held.add(PhysicalKeyboardKey.f8.usbHidUsage);
    await tester.pump(const Duration(milliseconds: 40));
    expect(c.read(screenPenProvider), isTrue);
    expect(c.read(drawingProvider).brush.tool, DrawTool.arrow);
    overlay.held.clear();
    await tester.pump(const Duration(milliseconds: 40));
    expect(c.read(screenPenProvider), isFalse);
    expect(c.read(drawingProvider).brush.tool, DrawTool.pen);
    unawaited(c.read(activeCallProvider.notifier).leave());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the microphone, the sound and the stream by keys above other programs', (tester) async {
    final (c, overlay) = await _call(tester);
    c.read(settingsProvider.notifier)
      ..set(hotkeySettings['hotkeys.mic']!, _key(PhysicalKeyboardKey.f7, HotkeyMode.hold))
      ..set(hotkeySettings['hotkeys.deafen']!, _key(PhysicalKeyboardKey.f8, HotkeyMode.toggle))
      ..set(hotkeySettings['hotkeys.stream']!, _key(PhysicalKeyboardKey.f9, HotkeyMode.toggle));
    Future<void> hold(PhysicalKeyboardKey? k) async {
      overlay.held.clear();
      if (k != null) overlay.held.add(k.usbHidUsage);
      await tester.pump(const Duration(milliseconds: 40));
    }

    SelfAudio now() => c.read(selfAudioProvider);
    c.read(selfAudioProvider.notifier).toggleMic();
    expect(now().mic, isFalse);
    await hold(PhysicalKeyboardKey.f7);
    expect(now().mic, isTrue);
    // Held longer: nothing changes.
    await tester.pump(const Duration(milliseconds: 90));
    expect(now().mic, isTrue);
    await hold(null);
    expect(now().mic, isFalse);

    await hold(PhysicalKeyboardKey.f8);
    await hold(null);
    expect(now().deafened, isTrue);
    await hold(PhysicalKeyboardKey.f8);
    await hold(null);
    expect(now().deafened, isFalse);

    await hold(PhysicalKeyboardKey.f9);
    await hold(null);
    expect(c.read(screenPickRequestProvider), 1);
    unawaited(c.read(activeCallProvider.notifier).leave());
    await tester.pump(const Duration(seconds: 1));
    // Without a call the stream has nothing to begin.
    await hold(PhysicalKeyboardKey.f9);
    expect(c.read(screenPickRequestProvider), 1);
  });

  testWidgets('"Do not disturb" by a key, also without a call', (tester) async {
    final client = FakeClient();
    final c = await pumpWithClient(
      tester,
      client,
      Consumer(
        builder: (_, ref, _) {
          ref.watch(hotkeysProvider);
          return const SizedBox();
        },
      ),
      overrides: [screenOverlayProvider.overrideWithValue(FakeOverlay())],
    );
    final before = c.read(privacyProvider)!.status;
    c
        .read(settingsProvider.notifier)
        .set(hotkeySettings['hotkeys.quiet']!, _key(PhysicalKeyboardKey.f6, HotkeyMode.toggle));
    await tester.sendKeyEvent(LogicalKeyboardKey.f6);
    await tester.pump(const Duration(milliseconds: 40));
    expect(c.read(privacyProvider)!.status, UserStatus.dnd);
    await tester.sendKeyEvent(LogicalKeyboardKey.f6);
    await tester.pump(const Duration(milliseconds: 40));
    expect(c.read(privacyProvider)!.status, before);
    c.read(settingsProvider.notifier).set(hotkeySettings['hotkeys.quiet']!, const Hotkey());
    await tester.pump(const Duration(milliseconds: 40));
  });

  testWidgets('settings: groups of keys are folded', (tester) async {
    await pumpWithClient(tester, FakeClient(), const SingleChildScrollView(child: HotkeysPanel()));
    expect(find.text('Microphone and headphones'), findsOneWidget);
    expect(find.text('Whiteboard'), findsNothing);
    await tester.tap(find.text('Drawing'));
    await tester.pumpAndSettle();
    expect(find.text('Whiteboard'), findsOneWidget);
    await tester.tap(find.text('Voice'));
    await tester.pumpAndSettle();
    expect(find.text('Microphone and headphones'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('settings: a key is assigned by pressing it and taken from another action', (tester) async {
    final draw = hotkeySettings['hotkeys.draw']!;
    final board = hotkeySettings['hotkeys.board']!;
    final c = await pumpWithClient(tester, FakeClient(), SettingsList.only([draw, board]));
    final store = c.read(settingsProvider.notifier);
    Future<void> assign(int row) async {
      await tester.tap(find.byType(AppButton).at(row));
      await tester.pump();
      expect(find.text('Press a key…'), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
    }

    await assign(0);
    expect(store.valueOf(draw).text, 'Ctrl + B');
    await tester.tap(find.text('While held'));
    await tester.pump();
    expect(store.valueOf(draw).mode, HotkeyMode.hold);
    await assign(1);
    expect(store.valueOf(board).text, 'Ctrl + B');
    expect(store.valueOf(draw).assigned, isFalse);
    await tester.tap(find.byTooltip('Remove the key'));
    await tester.pump();
    expect(find.text('Not set'), findsNWidgets(2));
    expect(c.read(hotkeyRecordingProvider), isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('a key just chosen does nothing until it is released', (tester) async {
    final draw = hotkeySettings['hotkeys.draw']!;
    final c = await pumpWithClient(tester, FakeClient(), SettingsList.only([draw]));
    await tester.tap(find.byType(AppButton).first);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    expect(c.read(settingsProvider.notifier).valueOf(draw).text, 'Ctrl + B');
    expect(find.text('Press a key…'), findsNothing);
    // Still held: the hotkeys keep silent.
    expect(c.read(hotkeyRecordingProvider), isTrue);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyB);
    expect(c.read(hotkeyRecordingProvider), isTrue);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(c.read(hotkeyRecordingProvider), isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
