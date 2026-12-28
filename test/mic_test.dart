// Threshold, gain and microphone test.

import 'dart:io';
import 'dart:ui' show PointerDeviceKind, Size;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/mic_calibration.dart';
import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/core/calls/voice_rack.dart';
import 'package:koksha/core/extensions/extensions.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/settings/setting.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/features/settings/ui/mic_calibration.dart';
import 'package:koksha/features/settings/ui/settings_screen.dart';
import 'package:koksha/ui/kit/kit.dart';

import 'support/fake_client.dart';
import 'support/fake_engine.dart';
import 'support/fake_extensions.dart';
import 'support/fake_microphone.dart';

/// The app with the settings open and the extension of the microphone turned on.
Future<ProviderContainer> _settings(
  WidgetTester tester,
  FakeMicrophone mic, {
  VoiceVersion version = VoiceVersion.legacy,
  List<Override> overrides = const [],
}) async {
  final c = await pumpWithClient(
    tester,
    FakeClient(),
    const SettingsScreen(),
    session: fakeSession,
    overrides: [
      microphoneProvider.overrideWithValue(mic),
      mediaDevicesProvider.overrideWith((ref) => Stream.value(const <MediaDeviceInfo>[])),
      extensionsCoreProvider.overrideWithValue(
        FakeExtensions([fakeExtension(name: microphoneExtension, origin: ExtensionOrigin.official)]),
      ),
      ...overrides,
    ],
  );
  c.read(extensionsProvider.notifier).start('');
  c.read(settingsProvider.notifier).set(voiceVersionSetting, version);
  await tester.pump(const Duration(seconds: 13));
  await tester.tap(find.text('Voice and microphone'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  return c;
}

/// Goes from the page to the settings of the old processing.
Future<void> _unfold(WidgetTester tester) => _press(tester, find.text('Open'));

/// Opens the presets under the modules of the rack.
Future<void> _openPresets(WidgetTester tester) async {
  await _unfold(tester);
  await _press(tester, find.text('Presets and calibration'));
}

Future<void> _press(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(what);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  late FakeMicrophone mic;
  final fullSpeed = <bool>[];

  setUp(() {
    mic = FakeMicrophone();
    debugWindowsOverride = true;
    fullSpeed.clear();
    ActiveCallController.inCall = (on) {
      fullSpeed.add(on);
      return true;
    };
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

  test('without the rack the voice stays as it is, only at the right volume and without the hum', () async {
    final c = ProviderContainer(
      overrides: [
        microphoneProvider.overrideWithValue(mic),
        settingsBackendProvider.overrideWithValue(
          // Left by the presets of earlier versions.
          MemorySettingsBackend({'calls.mic_eq': '1', 'calls.mic_eq_points': '120:-30:3', 'calls.auto_gain': '0'}),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(micEffectsProvider, (_, _) {});
    c.read(micVoicesProvider.notifier).apply('', (normal: -35, whisper: -50, shout: -15));
    await c.pump();
    final e = mic.effects!;
    expect((e.autoGain, e.clicks, e.gainDb), (true, false, 0));
    expect((e.gate, e.deess, e.compressor, e.limiter), (null, null, null, null));
    expect(e.lowCut, (hz: 100.0, slope: 12), reason: 'only the hum is removed');
    expect((e.eq, e.normal, e.whisper), (const <EqPoint>[], null, null));
    expect(c.read(settingsProvider.notifier).valueOf(noiseSuppressionSetting), isFalse);
  });

  test('the modules of the rack go to the core with their numbers', () async {
    final c = ProviderContainer(overrides: [microphoneProvider.overrideWithValue(mic)]);
    addTearDown(c.dispose);
    c.listen(micEffectsProvider, (_, _) {});
    final store = c.read(settingsProvider.notifier)
      ..set(voiceRackSetting, true)
      ..set(micGateSetting, true)
      ..set(micThresholdSetting, -40.0)
      ..set(micLowCutSetting, true)
      ..set(micLowCutHzSetting, 180.0)
      ..set(micLowCutSlopeSetting, 48)
      ..set(micDeessSetting, true)
      ..set(micCompressorSetting, true)
      ..set(micCompressorRatioSetting, 4.0)
      ..set(micLimiterSetting, true)
      ..set(micLimiterLevelSetting, -12.0);
    await c.pump();
    expect(mic.effects!.gate, (threshold: -40.0, reduce: 60.0, hold: 250.0, release: 120.0));
    expect(mic.effects!.lowCut, (hz: 180.0, slope: 48));
    expect(mic.effects!.deess, (hz: 5000.0, reduce: 6.0));
    expect(mic.effects!.compressor, (
      threshold: -22.0,
      ratio: 4.0,
      attack: 8.0,
      release: 150.0,
      knee: 8.0,
      makeup: 0.0,
    ));
    expect(mic.effects!.limiter, (ceiling: -12.0, release: 80.0));
    expect(micThresholdSetting.decode('-500'), -70);

    const points = [EqPoint(50, -36, 8), EqPoint(3000, 4.5)];
    store
      ..set(micEqPointsSetting, points)
      ..set(micLimiterSetting, false);
    await c.pump();
    expect((mic.effects!.eq, mic.effects!.limiter), (const <EqPoint>[], null));
    store.set(micEqSetting, true);
    await c.pump();
    expect(mic.effects!.eq, points);
    store.set(voiceRackSetting, false);
    await c.pump();
    expect((mic.effects!.eq, mic.effects!.compressor), (const <EqPoint>[], null), reason: 'the main switch');
    expect(mic.effects!.lowCut, isNotNull, reason: 'one of the basic settings');
    expect(store.valueOf(micEqPointsSetting), points, reason: 'the points stay for later');
    expect(micEqPointsSetting.decode('1:2'), isNull);
  });

  test('recorded noise is kept per microphone and replaces the usual suppression', () async {
    final settings = MemorySettingsBackend({'calls.voice_version': 'legacy'});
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
    store
      ..set(voiceRackSetting, true)
      ..set(micDenoiseSetting, true);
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
    final c = await _settings(tester, mic);
    c.read(settingsProvider.notifier).set(voiceRackSetting, true);
    await _unfold(tester);
    await _press(tester, find.text('Remove recorded noise'));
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
    expect(fullSpeed, [true], reason: 'Windows does not slow the app down in the background during a call');
    expect(c.read(activeCallProvider)?.micOn, isTrue);

    c.read(micListeningProvider.notifier).set(MicListen.alone);
    await Future<void>.delayed(Duration.zero);
    expect(mic.listening, isTrue);
    expect(c.read(activeCallProvider)?.micOn, isFalse);
    expect(c.read(micOpenProvider), isFalse, reason: 'the icon shows it too');
    // The microphone button ends the listening.
    c.read(selfAudioProvider.notifier).toggleMic();
    await Future<void>.delayed(Duration.zero);
    expect((mic.listening, c.read(activeCallProvider)?.micOn), (false, true));
    c.read(micListeningProvider.notifier).set(MicListen.alone);
    await Future<void>.delayed(Duration.zero);
    c.read(micListeningProvider.notifier).set(MicListen.off);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(activeCallProvider)?.micOn, isTrue);

    // Monitoring: the call goes on hearing me.
    c.read(micListeningProvider.notifier).set(MicListen.live);
    await Future<void>.delayed(Duration.zero);
    expect((mic.listening, c.read(activeCallProvider)?.micOn), (true, true));
    c.read(selfAudioProvider.notifier).toggleMic();
    await Future<void>.delayed(Duration.zero);
    expect((mic.listening, c.read(activeCallProvider)?.micOn), (true, false));
    c.read(selfAudioProvider.notifier).toggleMic();
    c.read(micListeningProvider.notifier).set(MicListen.off);
    await Future<void>.delayed(Duration.zero);
    await c.read(activeCallProvider.notifier).leave();
    expect(fullSpeed, [true, false], reason: 'after the call the system decides again');
  });

  testWidgets('equalizer: live sound, a point is added, dragged and removed', (tester) async {
    mic.spectrum = FrequencyView(sound: List.filled(96, -60), result: List.filled(96, -70));
    final c = await _settings(tester, mic);
    c.read(settingsProvider.notifier)
      ..set(voiceRackSetting, true)
      ..set(micEqSetting, true);
    await _unfold(tester);
    await _press(tester, find.text('Equalizer'));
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

  testWidgets('calibration is started by hand and tunes the gain', (tester) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    mic.noise = [-80, -90];
    mic.voices.addAll([-35, -33, null, -52, -15]);
    final c = await pumpWithClient(
      tester,
      FakeClient(),
      const MicCalibrationButton(),
      session: fakeSession,
      overrides: [microphoneProvider.overrideWithValue(mic), dataDirProvider.overrideWith((ref) async => '/data')],
    );
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tester.pumpAndSettle();
    expect(find.text('Microphone calibration'), findsNothing, reason: 'nobody is asked at the start');
    await tap('Calibrate microphone');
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
    final file = c.read(voiceSamplesProvider)['']!.file;
    expect(mic.kept, [
      for (final more in [false, true, true]) ('/data/voice/$file', more),
    ], reason: 'one sample of all');
    await tester.ensureVisible(find.text('Finish'));
    await tap('Finish');
    expect(c.read(micVoicesProvider)[''], (normal: -35.0, whisper: -52.0, shout: -15.0));
    expect(mic.learned, 11.5);
    expect(mic.stopped, 1);
    expect(find.text('Usual voice: -35 dB, automatic gain +12 dB'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
  });

  test('presets are values of settings and depend on the microphone', () {
    final even = factoryValues(FactoryPreset.even);
    expect(even[micEqSetting], isFalse, reason: 'nothing is known about the voice');
    const tone = [EqPoint(125, -2), EqPoint(4000, 3)];
    final studio = factoryValues(FactoryPreset.studio, sample: const VoiceSample('v.wav', tone));
    expect(studio[micEqPointsSetting], const [EqPoint(125, 0.5), EqPoint(4000, 5), EqPoint(8000, 2)]);
    expect(factoryValues(FactoryPreset.noisy)[micGateSetting], isFalse, reason: 'a threshold would be a guess');
    final noisy = factoryValues(
      FactoryPreset.noisy,
      level: -30,
      voice: (normal: -30, whisper: -45, shout: null),
      noise: true,
    );
    expect((noisy[micGateSetting], noisy[micThresholdSetting], noisy[micDenoiseSetting]), (true, -49.0, true));
    expect(noisy[micCompressorThresholdSetting], -28, reason: 'follows the volume of the voice');
    for (final s in [autoGainSetting, noiseSuppressionSetting, micClicksSetting, micGainSetting]) {
      expect(noisy.containsKey(s), isFalse, reason: 'the basic settings are not touched');
    }
  });

  testWidgets('the rack: presets, an own one, A/B, the sample, knobs and meters', (tester) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    mic
      ..voices.addAll([null, -30])
      ..meters = const VoiceMeters(input: -12, output: -18, compressor: -6, compressorInput: -10)
      ..tone = const [EqPoint(125, 2)];
    final c = await _settings(tester, mic, overrides: [dataDirProvider.overrideWith((ref) async => '/data')]);
    final store = c.read(settingsProvider.notifier);
    await _openPresets(tester);
    List<ToggleSetting> working() => [
      for (final (i, m) in tester.widgetList<AppRackModule>(find.byType(AppRackModule)).indexed)
        if (m.on) rackModules[i].on,
    ];
    expect(find.byType(AppRackModule), findsNWidgets(rackModules.length));
    expect(find.text('No processing'), findsOneWidget);

    // Any module is turned on by itself; what was left on before does not come back with it.
    store.set(micDeessSetting, true);
    await tester.pump();
    expect(working(), [micLowCutSetting], reason: 'on by default');
    Finder power(String module) =>
        find.descendant(of: find.widgetWithText(AppRackModule, module), matching: find.byIcon(AppIcons.power));
    await _press(tester, power('Low-frequency suppression'));
    expect(working(), isEmpty);
    await _press(tester, power('Low-frequency suppression'));
    expect(working(), [micLowCutSetting]);
    expect(store.valueOf(voiceRackSetting), isFalse, reason: 'the low cut works without the rack');
    await _press(tester, power('Compressor'));
    expect(working(), [micLowCutSetting, micCompressorSetting]);
    await _press(tester, power('Compressor'));
    await _press(tester, find.text('Process the voice'));
    expect(working(), [micLowCutSetting]);

    await _press(tester, find.text('Process the voice'));
    expect(find.text('Natural'), findsOneWidget, reason: 'the first time it starts with a preset');
    expect(store.valueOf(micCompressorSetting), isTrue);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('-12 dB'), findsOneWidget);
    expect(find.text('-6 dB'), findsOneWidget, reason: 'the compressor shows its work');

    // The compressor: its curve and a knob.
    await _press(tester, find.text('Compressor'));
    expect(tester.widget<AppCompressorGraph>(find.byType(AppCompressorGraph)).input.value, -10);
    final ratio = find.widgetWithText(AppKnob, 'Ratio');
    await tester.drag(ratio, const Offset(0, -60), kind: PointerDeviceKind.mouse);
    await tester.pump();
    expect(store.valueOf(micCompressorRatioSetting), greaterThan(4));
    expect(find.text('Changed by hand'), findsOneWidget);

    // B starts as a copy, A comes back untouched.
    final mine = store.valueOf(micCompressorRatioSetting);
    await _press(tester, find.text('B'));
    await _press(tester, find.text('Changed by hand'));
    await tester.tap(find.text('Radio host').last);
    await tester.pumpAndSettle();
    expect(store.valueOf(micCompressorRatioSetting), 4);
    await _press(tester, find.text('A'));
    expect(store.valueOf(micCompressorRatioSetting), mine);

    // An own preset: saved, chosen, deleted.
    await _press(tester, find.byTooltip('Save as a preset'));
    await tester.enterText(find.byType(AppTextField).last, 'My voice');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('My voice'), findsOneWidget);
    final saved = c.read(ownPresetsProvider)['My voice']!;
    expect(saved[micCompressorRatioSetting], mine);
    store.set(micCompressorRatioSetting, 2.5);
    await tester.pump();
    expect(find.text('Changed by hand'), findsOneWidget);
    store.set(micCompressorRatioSetting, mine);
    await tester.pump();
    c.invalidate(ownPresetsProvider);
    await tester.pump();
    expect(find.text('My voice'), findsOneWidget, reason: 'kept on the device');
    await _press(tester, find.byTooltip('Delete the preset'));
    expect(c.read(ownPresetsProvider), isEmpty);

    // The sample plays with the settings as they are.
    expect(find.text('Play my sample'), findsNothing);
    await _press(tester, find.text('Record a sample'));
    expect(find.textContaining('No voice was heard'), findsOneWidget);
    await _press(tester, find.text('Record a sample'));
    await _press(tester, find.text('Play my sample'));
    expect(mic.playing, mic.kept.single.$1);
    c.read(micListeningProvider.notifier).set(MicListen.alone);
    expect(mic.playing, isNull, reason: 'either the sample or the own voice is heard');
    c.read(micListeningProvider.notifier).set(MicListen.off);
    await tester.pump();
    await _press(tester, find.text('Play my sample'));

    // Left the page: silence.
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(mic.playing, isNull);
  });

  testWidgets('calls page: the meter, the threshold mark, "Hear yourself"', (tester) async {
    final c = await _settings(tester, mic);
    expect(mic.started, [('', '')]);
    AppLevelMeter meter() => tester.widget(find.byType(AppLevelMeter).first);
    expect(meter().level, closeTo(0.5, 0.001));
    expect(meter().mark, isNull);
    expect(find.text('Automatic gain', skipOffstage: false), findsNothing, reason: 'moved to the extension');

    final store = c.read(settingsProvider.notifier)
      ..set(micGateSetting, true)
      ..set(micThresholdSetting, -50.0);
    await tester.pump();
    expect(meter().mark, isNull, reason: 'the rack is off');
    store.set(voiceRackSetting, true);
    await tester.pump();
    expect(meter().mark, closeTo(20 / 70, 0.001));

    store.set(microphoneSetting, 'usb');
    await tester.pump();
    await tester.pump();
    expect(mic.started.last, ('usb', ''));

    await tester.ensureVisible(find.text('Hear myself').first);
    await tester.pump();
    await tester.tap(find.text('Hear myself').first);
    await tester.pump();
    expect(mic.listening, isTrue);
    expect(find.text('Stop'), findsOneWidget);

    // Left the page: the microphone is released.
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(mic.stopped, 1);
    expect(mic.listening, isFalse);
  });

  testWidgets('the page of the voice: New by default, a level, its tuning and the way to the old settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = await _settings(tester, mic, version: VoiceVersion.fresh);
    c.listen(micEffectsProvider, (_, _) {});
    final store = c.read(settingsProvider.notifier);
    expect(voiceVersionSetting.defaultValue, VoiceVersion.fresh);
    expect((mic.voice!.noise, mic.voice!.even, mic.voice!.gain, mic.voice!.target), (18, 0.3, true, -25));
    expect((mic.voice!.clicks, mic.voice!.declip, mic.voice!.silence), (true, true, false));
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('New'), lessThan(top('MICROPHONE LEVEL')));
    expect(top('VOLUME OF THE VOICE'), lessThan(top('Noise removal')));
    expect(find.text('Silence between words'), findsNothing);
    expect(find.text('Restore as it was'), findsNothing);

    // Without noise removal there is nothing to find clicks with.
    await _press(tester, find.text('Off').first);
    expect((mic.voice!.noise, mic.voice!.clicks), (0, false));
    expect(find.text('Works together with noise removal.'), findsOneWidget);
    await _press(tester, find.text('Automatic volume'));
    expect(mic.voice!.gain, isFalse);
    expect(tester.widget<AppSlider>(find.byType(AppSlider).last).onChanged, isNull);

    // Every level keeps its own.
    await _press(tester, find.text('Maximum'));
    expect((mic.voice!.noise, mic.voice!.even, mic.voice!.silence, mic.voice!.gain), (40, 1, true, true));
    expect(top('Silence between words'), greaterThan(top('Automatic volume')));
    await _press(tester, find.text('Standard'));
    expect(mic.voice!.noise, 0);
    await _press(tester, find.text('Restore as it was'));
    expect((mic.voice!.noise, mic.voice!.gain), (18, true));

    await _press(tester, find.text('None'));
    expect((mic.voice!.noise, mic.voice!.even, mic.voice!.gain, mic.voice!.declip), (0, 0, false, false));
    expect(find.text('Noise removal'), findsNothing);
    await _press(tester, find.text('Standard'));

    // Trouble is said on the page.
    mic.state = VoiceState.slow;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.textContaining('cannot keep up'), findsOneWidget);

    await _press(tester, find.text('Legacy'));
    expect(mic.voice, isNull);
    expect(find.text('Noise removal'), findsNothing);
    await _unfold(tester);
    expect(find.text('Echo cancellation'), findsOneWidget);
    for (final label in ['Automatic gain', 'Noise suppression', 'Remove mouse and keyboard clicks']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('MICROPHONE GAIN'), findsOneWidget);
    expect(find.byType(AppRackModule), findsNWidgets(rackModules.length));
    expect(find.text('Turn on Legacy'), findsNothing);
    store.set(voiceVersionSetting, VoiceVersion.fresh);
    await tester.pump();
    await _press(tester, find.text('Turn on Legacy'));
    expect(store.valueOf(voiceVersionSetting), VoiceVersion.legacy);

    // Turned off, the extension shows nothing; the request to open it is used once.
    c.read(extensionsProvider.notifier).enable(microphoneExtension, on: false);
    await tester.pump();
    expect(find.text('Automatic gain'), findsNothing);
    expect(find.textContaining('Turn the extension on'), findsOneWidget);
    await _press(tester, find.text('Notifications'));
    await _press(tester, find.text('Extensions'));
    expect(find.textContaining('Turn the extension on'), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('what the new processing has learned is remembered for every microphone', (tester) async {
    final settings = MemorySettingsBackend();
    ProviderContainer app() {
      final c = ProviderContainer(
        overrides: [microphoneProvider.overrideWithValue(mic), settingsBackendProvider.overrideWithValue(settings)],
      );
      return c..listen(voiceMemoryProvider, (_, _) {});
    }

    final c = app();
    expect(mic.memory, isEmpty);
    mic.memory = [1.23456789, -2];
    await tester.pump(const Duration(seconds: 16));
    c.read(settingsProvider.notifier).set(microphoneSetting, 'usb');
    await tester.pump(const Duration(milliseconds: 1));
    expect(mic.memory, isEmpty, reason: 'another microphone');
    mic.memory = [5];
    c.dispose();
    final again = app();
    expect(mic.memory, [5]);
    again.read(settingsProvider.notifier).set(microphoneSetting, '');
    await tester.pump(const Duration(milliseconds: 1));
    expect(mic.memory, [1.23457, -2]);
    again.dispose();
  });
}
