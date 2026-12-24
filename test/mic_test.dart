// Threshold, gain and microphone test.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/mic_calibration.dart';
import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/features/settings/ui/mic_calibration.dart';
import 'package:koksha/features/settings/ui/settings_screen.dart';
import 'package:koksha/ui/kit/kit.dart';

import 'support/fake_client.dart';
import 'support/fake_engine.dart';
import 'support/fake_microphone.dart';

void main() {
  late FakeMicrophone mic;

  setUp(() {
    mic = FakeMicrophone();
    debugWindowsOverride = true;
  });
  tearDown(() => debugWindowsOverride = null);

  test('the flutter_webrtc version is the one rust/src/mic/windows.rs is written for', () {
    // Call processing invokes plugin methods by their numbers. If the version
    // changed, check the numbers against the headers (the list is at the start
    // of windows.rs) and fix them here.
    final lock = File('pubspec.lock').readAsStringSync();
    final version = RegExp(r'\n  flutter_webrtc:\n(?:    .*\n)*?    version: "([^"]+)"').firstMatch(lock)?.group(1);
    expect(version, '1.7.0');
  });

  test('threshold and gain from settings go to the core', () async {
    final c = ProviderContainer(overrides: [microphoneProvider.overrideWithValue(mic)]);
    addTearDown(c.dispose);
    c.listen(micEffectsProvider, (_, _) {});
    expect((mic.effects!.gateDb, mic.effects!.gainDb), (null, 0.0));
    expect(mic.effects!.lowCut, (hz: 100.0, slope: 12));
    expect(mic.effects!.limiter, (ceiling: -3.0, release: 80.0));
    final store = c.read(settingsProvider.notifier);
    store.set(micGainSetting, 6.0);
    store.set(micThresholdSetting, -40.0);
    await c.pump();
    expect((mic.effects!.gateDb, mic.effects!.gainDb), (null, 6.0), reason: 'sensitivity is automatic: no threshold');
    store.set(micAutoSetting, false);
    await c.pump();
    expect((mic.effects!.gateDb, mic.effects!.gainDb), (-40.0, 6.0));
    expect(micThresholdSetting.decode('-500'), -70);

    store.set(highPassHzSetting, 180.0);
    store.set(highPassSlopeSetting, 48);
    store.set(micLimiterLevelSetting, -12.0);
    const points = [EqPoint(50, -36, 8), EqPoint(3000, 4.5)];
    store.set(micEqPointsSetting, points);
    await c.pump();
    expect(mic.effects!.lowCut, (hz: 180.0, slope: 48));
    expect(mic.effects!.limiter!.ceiling, -12);
    expect(mic.effects!.eq, points);
    store.set(micEqSetting, false);
    store.set(highPassSetting, false);
    store.set(micLimiterSetting, false);
    await c.pump();
    expect((mic.effects!.eq, mic.effects!.lowCut, mic.effects!.limiter), (const <EqPoint>[], null, null));
    expect(store.valueOf(micEqPointsSetting), points, reason: 'the points stay for later');
    expect(micEqPointsSetting.decode('1:2'), isNull);
  });

  test('recorded noise is kept per microphone and replaces the usual suppression', () async {
    final settings = MemorySettingsBackend();
    ProviderContainer app() {
      final c = ProviderContainer(
        overrides: [microphoneProvider.overrideWithValue(mic), settingsBackendProvider.overrideWithValue(settings)],
      );
      addTearDown(c.dispose);
      c.listen(micEffectsProvider, (_, _) {});
      return c;
    }

    final c = app();
    final store = c.read(settingsProvider.notifier);
    store.set(micDenoiseSetting, true);
    await c.pump();
    expect(mic.effects!.noise, isNull, reason: 'nothing is recorded yet');
    expect(await c.read(noiseSamplesProvider.notifier).record(), isFalse, reason: 'nothing was heard');

    mic.noise = [-80.123, -90];
    expect(await c.read(noiseSamplesProvider.notifier).record(), isTrue);
    await c.pump();
    expect(mic.effects!.noise!.sample, [-80.1, -90]);
    expect(mic.effects!.noise!.reduce, 24);

    store.set(microphoneSetting, 'usb');
    await c.pump();
    expect(mic.effects!.noise, isNull, reason: 'another microphone has its own noise');
    store.set(microphoneSetting, '');
    await c.pump();

    expect(app().read(activeNoiseProvider), [-80.1, -90], reason: 'kept after a restart');
  });

  testWidgets('the noise is recorded with a button and removal turns on', (tester) async {
    mic.noise = [-80, -90];
    final c = await pumpWithClient(
      tester,
      FakeClient(),
      const SettingsScreen(),
      session: fakeSession,
      overrides: [
        microphoneProvider.overrideWithValue(mic),
        mediaDevicesProvider.overrideWith((ref) async => const <MediaDeviceInfo>[]),
      ],
    );
    await tester.tap(find.text('Voice and microphone'));
    await tester.pump(const Duration(milliseconds: 200));
    final button = find.text('Record noise', skipOffstage: false);
    await tester.ensureVisible(button);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(button);
    await tester.pump();
    await tester.pump();
    expect(find.text('Record noise again', skipOffstage: false), findsOneWidget);
    expect(c.read(settingsProvider.notifier).valueOf(micDenoiseSetting), isTrue);
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
  });

  test('in a call the processing is attached, and "Hear yourself" turns the microphone off', () async {
    const me = 'me@a';
    final client = FakeClient();
    const call = CallInfo(
      callId: 'c1',
      roomId: '!r',
      startedBy: me,
      startedAt: 1,
      members: [CallMemberInfo(muted: false, user: me, name: 'me', deviceId: 'A', joinedAt: 1, me: true)],
    );
    client.onJoin = (_) =>
        const JoinedCall(call: call, url: 'wss://lk', livekitRoom: 't', token: 't', identity: '$me|A');
    final engine = FakeEngine();
    final c = ProviderContainer(
      overrides: [
        clientProvider.overrideWithValue(client),
        callEngineFactoryProvider.overrideWithValue(() => engine),
        microphoneProvider.overrideWithValue(mic),
      ],
    );
    addTearDown(c.dispose);
    c.listen(activeCallProvider, (_, _) {});
    await c.read(activeCallProvider.notifier).join('!r');
    await Future<void>.delayed(Duration.zero);
    expect(mic.attached, 1);
    expect(c.read(activeCallProvider)?.micOn, isTrue);

    c.read(micListeningProvider.notifier).set(true);
    await Future<void>.delayed(Duration.zero);
    expect(mic.listening, isTrue);
    expect(c.read(activeCallProvider)?.micOn, isFalse);
    expect(c.read(micOpenProvider), isFalse, reason: 'the icon shows it too');
    // The microphone button ends the listening.
    c.read(selfAudioProvider.notifier).toggleMic();
    await Future<void>.delayed(Duration.zero);
    expect((mic.listening, c.read(activeCallProvider)?.micOn), (false, true));
    c.read(micListeningProvider.notifier).set(true);
    await Future<void>.delayed(Duration.zero);
    c.read(micListeningProvider.notifier).set(false);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(activeCallProvider)?.micOn, isTrue);
  });

  testWidgets('equalizer: live sound, a point is added, dragged and removed', (tester) async {
    mic.spectrum = FrequencyView(sound: List.filled(96, -60), result: List.filled(96, -70));
    final c = await pumpWithClient(
      tester,
      FakeClient(),
      const SettingsScreen(),
      session: fakeSession,
      overrides: [
        microphoneProvider.overrideWithValue(mic),
        mediaDevicesProvider.overrideWith((ref) async => const <MediaDeviceInfo>[]),
      ],
    );
    await tester.tap(find.text('Voice and microphone'));
    await tester.pump(const Duration(milliseconds: 200));
    final graph = find.byType(AppFrequencyGraph, skipOffstage: false);
    await tester.ensureVisible(graph);
    await tester.pump(const Duration(milliseconds: 100));
    final view = tester.widget<AppFrequencyGraph>(graph).view.value;
    expect((view.sound.first, view.result.first, view.noise.first), (-60, -70, -60));

    List<EqPoint> points() => c.read(settingsProvider.notifier).valueOf(micEqPointsSetting);
    final center = tester.getCenter(graph);
    final drag = await tester.startGesture(center);
    await tester.pump();
    expect(points().single.hz, closeTo(632, 2));
    for (var i = 0; i < 4; i++) {
      await drag.moveBy(const Offset(0, 15));
    }
    await drag.up();
    await tester.pump(const Duration(seconds: 1));
    expect(points().single.gain, closeTo(-26.5, 1));
    expect(find.byTooltip('Remove the point'), findsOneWidget);

    final at = center + const Offset(0, 60);
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(at);
    await tester.pump();
    expect(points(), isEmpty);

    // Leaving the page stops the test and the polling.
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(mic.stopped, 1);
  });

  testWidgets('calibration is offered once per microphone and tunes the gain', (tester) async {
    mic.noise = [-80, -90];
    mic.voices.addAll([-35, -33, null, -52, -15]);
    final c = await pumpWithClient(
      tester,
      FakeClient(),
      const MicCalibrationOffer(child: AppText('')),
      session: fakeSession,
      overrides: [microphoneProvider.overrideWithValue(mic)],
    );
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tester.pumpAndSettle();
    expect(find.text('Microphone calibration'), findsOneWidget);
    expect(mic.started, isEmpty, reason: 'the microphone is not touched before "Start"');
    await tap('Start');
    expect(mic.started, isNotEmpty);
    await tap('Record');
    expect(c.read(noiseSamplesProvider)[''], [-80, -90]);
    expect(
      c.read(activeNoiseProvider),
      isNull,
      reason: 'the usual noise suppression stays on until this one is chosen',
    );
    expect(find.textContaining('Shops were just opening'), findsOneWidget);
    await tap('Record');
    expect(find.textContaining('children are asleep'), findsOneWidget);
    await tap('Record');
    expect(find.textContaining('Try a quieter whisper'), findsOneWidget);
    await tap('Try again');
    expect(find.textContaining('No voice was heard'), findsOneWidget);
    await tap('Try again');
    expect(find.textContaining('We won!'), findsOneWidget);
    await tap('Record');
    await tap('Finish');
    expect(c.read(micVoicesProvider)[''], (normal: -35.0, whisper: -52.0, shout: -15.0));
    expect(mic.learned, 15);
    expect(c.read(calibrationOfferProvider), isNull);
    expect(mic.stopped, 1);

    // Another microphone: offered again, "Not now" is remembered.
    c.read(settingsProvider.notifier).set(microphoneSetting, 'usb');
    await tester.pumpAndSettle();
    await tap('Not now');
    expect(find.text('Microphone calibration'), findsNothing);
    expect(c.read(calibrationOfferProvider), isNull);
    expect(c.read(micVoicesProvider)['usb'], (normal: null, whisper: null, shout: null));
  });

  testWidgets('calls page: the meter, the threshold mark, "Hear yourself"', (tester) async {
    final c = await pumpWithClient(
      tester,
      FakeClient(),
      const SettingsScreen(),
      session: fakeSession,
      overrides: [
        microphoneProvider.overrideWithValue(mic),
        mediaDevicesProvider.overrideWith((ref) async => const <MediaDeviceInfo>[]),
      ],
    );
    await tester.tap(find.text('Voice and microphone'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(mic.started, [('', '')]);
    AppLevelMeter meter() => tester.widget(find.byType(AppLevelMeter));
    expect(meter().level, closeTo(0.5, 0.001));
    expect(meter().mark, isNull);
    AppSlider slider(int i) => tester.widget(find.byType(AppSlider, skipOffstage: false).at(i));
    expect(slider(1).onChanged, isNull, reason: 'the threshold does not work while sensitivity is automatic');

    // What calibration has found out, and what the automatic gain does about it.
    expect(find.textContaining('automatic gain'), findsNothing);
    c.read(micVoicesProvider.notifier).apply('', (normal: -35, whisper: null, shout: -15));
    await tester.pump();
    expect(find.text('Usual voice: -35 dB, automatic gain +15 dB'), findsOneWidget);
    expect(find.textContaining('Whisper:'), findsNothing);

    final store = c.read(settingsProvider.notifier);
    store.set(micAutoSetting, false);
    await tester.pump();
    expect(meter().mark, closeTo(20 / 70, 0.001));
    expect(slider(1).onChanged, isNotNull);
    expect(find.text('-50 dB', skipOffstage: false), findsOneWidget);

    store.set(microphoneSetting, 'usb');
    await tester.pump();
    await tester.pump();
    expect(mic.started.last, ('usb', ''));

    await tester.tap(find.text('Hear myself').first);
    await tester.pump();
    expect(mic.listening, isTrue);
    expect(find.text('Stop'), findsNWidgets(2), reason: 'also next to the equalizer');

    // Left the page: the microphone is released.
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(mic.stopped, 1);
    expect(mic.listening, isFalse);
  });
}
