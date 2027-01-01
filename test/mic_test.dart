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
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
import 'package:koksha/features/settings/ui/mic_calibration.dart';
import 'package:koksha/features/settings/ui/settings_screen.dart';
import 'package:koksha/ui/kit/kit.dart';

import 'support/fake_client.dart';
import 'support/fake_engine.dart';
import 'support/fake_extensions.dart';
import 'support/fake_microphone.dart';

FakeExtensions _extension({bool paused = false}) =>
    FakeExtensions([fakeExtension(name: microphoneExtension, origin: ExtensionOrigin.official, paused: paused)]);

/// What the microphone does with these stored settings; the own rack works when [tuned].
Future<ProviderContainer> _core(FakeMicrophone mic, {bool tuned = true, SettingsBackend? settings}) async {
  final c = ProviderContainer(
    overrides: [
      microphoneProvider.overrideWithValue(mic),
      extensionsCoreProvider.overrideWithValue(_extension(paused: !tuned)),
      settingsBackendProvider.overrideWithValue(settings ?? MemorySettingsBackend()),
    ],
  );
  addTearDown(c.dispose);
  c
    ..listen(micEffectsProvider, (_, _) {})
    ..listen(rackStartProvider, (_, _) {});
  c.read(extensionsProvider.notifier).start('');
  await c.pump();
  await Future<void>.delayed(Duration.zero);
  await c.pump();
  return c;
}

/// The app with the settings open; the extension of the microphone works when [tuned].
Future<ProviderContainer> _settings(
  WidgetTester tester,
  FakeMicrophone mic, {
  bool tuned = true,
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
      extensionsCoreProvider.overrideWithValue(_extension(paused: !tuned)),
      ...overrides,
    ],
  );
  c.read(extensionsProvider.notifier).start('');
  await tester.pump(const Duration(seconds: 13));
  await tester.tap(find.text('Voice and microphone'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  return c;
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

  group('on a phone', () {
    setUp(() {
      debugWindowsOverride = false;
      debugLinuxOverride = false;
      debugPhoneOverride = true;
    });
    tearDown(() {
      debugLinuxOverride = null;
      debugPhoneOverride = null;
    });

    test('noise is left to the call unless the network is chosen; the former switch is understood', () async {
      final c = await _core(mic, settings: MemorySettingsBackend({'calls.noise_suppression': '0'}));
      final store = c.read(settingsProvider.notifier);
      expect(store.valueOf(phoneNoiseSetting), PhoneNoise.off);
      expect((mic.voice.noise, mic.voice.clicks, mic.voice.gain, mic.voice.declip), (0, false, true, true));
      store.set(phoneNoiseSetting, PhoneNoise.network);
      await c.pump();
      expect((mic.voice.noise, mic.voice.clicks), (18, true));
      expect(c.read(micTunedProvider), isFalse, reason: 'the rack is for computers');
    });

    testWidgets('a page without a test and levels; says when the network cannot keep up', (tester) async {
      final c = await _settings(tester, mic);
      expect(find.text('Hear myself'), findsNothing);
      expect(c.read(settingsProvider.notifier).valueOf(phoneNoiseSetting), PhoneNoise.usual);
      mic.state = VoiceState.slow;
      const trouble = 'The phone cannot keep up, so the usual noise suppression works now.';
      expect(find.text(trouble), findsNothing);
      await _press(tester, find.text('Neural'));
      expect(c.read(settingsProvider.notifier).valueOf(phoneNoiseSetting), PhoneNoise.network);
      expect(find.text(trouble), findsOneWidget);
    });
  });

  test('the usual processing is the cleaning alone', () async {
    final c = await _core(mic, tuned: false, settings: MemorySettingsBackend({'calls.mic_eq': '1'}));
    final e = mic.effects!;
    expect((e.voice!.noise, e.voice!.even, e.voice!.gain, e.voice!.target), (18, 0.3, true, -25));
    expect((e.declip, e.clicks, e.autoGainTo, e.gainDb, e.lowCut), (false, false, null, 0, null));
    expect((e.gate, e.deess, e.compressor, e.limiter, e.eq), (null, null, null, null, const <EqPoint>[]));

    // The switch at the top: the own rack works, and back.
    c.read(extensionsProvider.notifier).pause(microphoneExtension, on: false);
    await c.pump();
    expect(mic.effects!.lowCut, isNotNull);
    c.read(extensionsProvider.notifier).pause(microphoneExtension, on: true);
    await c.pump();
    expect(mic.effects!.lowCut, isNull);
  });

  test('the modules of the rack go to the core in their order with their numbers', () async {
    final c = await _core(mic);
    final store = c.read(settingsProvider.notifier)
      ..set(micGateSetting, true)
      ..set(micThresholdSetting, -40.0)
      ..set(micLowCutHzSetting, 180.0)
      ..set(micLowCutSlopeSetting, 48)
      ..set(micDeessSetting, true)
      ..set(micCompressorSetting, true)
      ..set(micCompressorRatioSetting, 4.0)
      ..set(micLimiterSetting, true)
      ..set(micLimiterLevelSetting, -12.0)
      ..set(micOrderSetting, MicModule.values.reversed.toList());
    await c.pump();
    expect(mic.effects!.order, MicModule.values.reversed);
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
    expect(micOrderSetting.decode('noise,eq'), isNull);
    expect(micOrderSetting.decode('noise,noise,eq,voice,gate,deesser'), isNull);

    const points = [EqPoint(50, -36, 8), EqPoint(3000, 4.5)];
    store
      ..set(micEqPointsSetting, points)
      ..set(micLimiterSetting, false);
    await c.pump();
    expect((mic.effects!.eq, mic.effects!.limiter), (const <EqPoint>[], null));
    store.set(micEqSetting, true);
    await c.pump();
    expect(mic.effects!.eq, points);
    expect(micEqPointsSetting.decode('1:2'), isNull);
  });

  test('noise, clicks and the volume work the new way, the former one or not at all', () async {
    final c = await _core(mic);
    final store = c.read(settingsProvider.notifier);
    MicEffects now() => mic.effects!;
    expect((now().voice!.noise, now().voice!.clicks, now().voice!.gain), (18, true, true));
    expect((now().clicks, now().autoGainTo, now().gainDb), (false, null, 0));

    store
      ..set(micClicksWaySetting, MicWay.former)
      ..set(micGainWaySetting, MicWay.former)
      ..set(micVolumeSetting, -20.0)
      ..set(micGainSetting, 6.0);
    await c.pump();
    expect((now().voice!.clicks, now().voice!.gain), (false, false), reason: 'never both');
    expect((now().clicks, now().autoGainTo, now().gainDb), (true, -20, 0));
    store.set(micNoiseWaySetting, MicWay.former);
    await c.pump();
    expect((now().voice!.noise, now().usualNoise), (0, true), reason: 'noise is left to WebRTC');

    store
      ..set(micNoiseWaySetting, MicWay.off)
      ..set(micClicksWaySetting, MicWay.fresh)
      ..set(micSilenceSetting, 100.0)
      ..set(micGainWaySetting, MicWay.off);
    await c.pump();
    expect((now().voice!.noise, now().voice!.clicks, now().voice!.silence), (0, false, 0), reason: 'no network');
    expect(now().usualNoise, isFalse);
    expect((now().autoGainTo, now().gainDb), (null, 6));
  });

  test('Legacy works without the network, with the settings it had', () async {
    final settings = MemorySettingsBackend({'calls.voice_version': 'legacy', 'calls.noise_suppression': '1'});
    final c = await _core(mic, settings: settings, tuned: false);
    final e = mic.effects!;
    expect((e.voice, e.usualNoise, e.clicks, e.autoGainTo), (null, true, false, legacyVolume));
    expect((e.lowCut?.hz, e.gate, e.compressor), (100, null, null));
    final store = c.read(settingsProvider.notifier)
      ..set(legacyNoiseSetting, false)
      ..set(legacyGainSetting, false)
      ..set(legacyClicksSetting, true)
      ..set(micLowCutSetting, false);
    await c.pump();
    expect((mic.effects!.usualNoise, mic.effects!.clicks), (false, true));
    expect((mic.effects!.autoGainTo, mic.effects!.lowCut), (null, null));
    store.set(voiceVersionSetting, VoiceVersion.fresh);
    await c.pump();
    expect((mic.voice.noise, mic.effects!.usualNoise), (18, false));
  });

  testWidgets('Legacy is chosen on the page and shows its own settings', (tester) async {
    final c = await _settings(tester, mic, tuned: false);
    final former = find.text('Remove mouse and keyboard clicks', skipOffstage: false);
    expect(former, findsNothing);
    await _press(tester, find.text('Legacy'));
    expect(c.read(settingsProvider.notifier).valueOf(voiceVersionSetting), VoiceVersion.legacy);
    expect(former, findsOneWidget);
    expect(find.text('Standard', skipOffstage: false), findsNothing);
    expect(c.read(currentMicEffectsProvider).voice, isNull);
  });

  test('the rack begins with what was heard before it', () async {
    // The usual processing, tuned by the person.
    var settings = MemorySettingsBackend({'calls.voice_level': 'most', 'calls.voice_volume': '-20.0'});
    await _core(mic, settings: settings);
    expect((mic.voice.noise, mic.voice.even, mic.voice.silence, mic.voice.target), (40, 1, 1, -20));
    expect(mic.effects!.declip, isTrue);

    // Legacy with its modules.
    final old = {
      'calls.voice_version': 'legacy',
      'calls.voice_rack': '1',
      'calls.mic_compressor': '1',
      'calls.mic_clicks': '1',
      'calls.noise_suppression': '1',
      'calls.voice_presets': '{"Mine":{"calls.mic_gate":"1","calls.mic_threshold":"-41.0"}}',
    };
    settings = MemorySettingsBackend(old);
    final c = await _core(mic, settings: settings);
    var e = mic.effects!;
    expect((e.voice!.noise, e.voice!.gain, e.voice!.even, e.declip), (0, false, 0, false));
    expect(e.usualNoise, isTrue);
    expect((e.clicks, e.autoGainTo, e.compressor != null), (true, -24, true));
    expect(e.order.indexOf(MicModule.gate), lessThan(e.order.indexOf(MicModule.voice)));
    final mine = c.read(ownPresetsProvider)['Mine']!;
    expect((mine[micGateSetting], mine[micThresholdSetting]), (true, -41));
    expect((mine[micNoiseWaySetting], mine[micGainWaySetting]), (MicWay.former, MicWay.former));
    c.read(settingsProvider.notifier).set(micClicksWaySetting, MicWay.off);
    await c.pump();
    await _core(mic, settings: settings);
    expect(mic.effects!.clicks, isFalse, reason: 'only once');

    // The rack of Legacy was off, or New worked: its modules stay silent.
    await _core(mic, settings: MemorySettingsBackend({...old, 'calls.voice_rack': '0'}));
    expect(mic.effects!.compressor, isNull);
    final fresh = await _core(mic, settings: MemorySettingsBackend({...old, 'calls.voice_version': 'fresh'}));
    e = mic.effects!;
    expect((e.voice!.noise, e.compressor), (18, null));
    expect(fresh.read(ownPresetsProvider)['Legacy']![micCompressorSetting], isTrue, reason: 'kept as a preset');
  });

  test('a preset goes through a file without anything recorded', () async {
    final c = await _core(mic);
    final presets = c.read(ownPresetsProvider.notifier);
    final store = c.read(settingsProvider.notifier)
      ..set(microphoneSetting, 'usb-secret')
      ..set(micThresholdSetting, -41.0)
      ..set(micOrderSetting, MicModule.values.reversed.toList());
    final file = presets.export('Mine');
    expect(file, isNot(contains('usb-secret')));
    store
      ..set(micThresholdSetting, -50.0)
      ..set(micOrderSetting, MicModule.values);
    expect((presets.load(file), presets.load(file)), ('Mine', 'Mine 2'));
    final loaded = c.read(ownPresetsProvider)['Mine']!;
    expect(loaded[micThresholdSetting], -41);
    expect(loaded[micOrderSetting], MicModule.values.reversed);
    for (final wrong in ['', '[]', '{"kind":"x"}', '{"kind":"koksha-microphone-preset","settings":5}']) {
      expect(presets.load(wrong), isNull);
    }
    final odd = presets.load(
      '{"kind":"koksha-microphone-preset","name":7,"settings":{"calls.mic_threshold":"-900","calls.mic_gate":3,"calls.language":"de"}}',
    );
    expect(c.read(ownPresetsProvider)[odd]![micThresholdSetting], -70);
    expect(c.read(ownPresetsProvider)[odd]!.keys.map((s) => s.key), isNot(contains('calls.language')));
  });

  test('recorded noise is kept per microphone', () async {
    final settings = MemorySettingsBackend();
    final c = await _core(mic, settings: settings);
    final store = c.read(settingsProvider.notifier)..set(micDenoiseSetting, true);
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

    await _core(mic, settings: settings);
    expect(mic.effects!.noise!.sample, [-80.1, -90], reason: 'kept after a restart');
  });

  testWidgets('the noise is recorded with a button and removal turns on', (tester) async {
    mic.noise = [-80, -90];
    final c = await _settings(tester, mic);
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
    c.read(settingsProvider.notifier).set(micEqSetting, true);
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
    expect(c.read(settingsProvider.notifier).valueOf(micDenoiseSetting), isFalse, reason: 'until it is chosen');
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

  test('presets are values of settings and keep the volume of the person', () {
    final even = factoryValues(FactoryPreset.even, volume: -25);
    expect(even[micEqSetting], isFalse, reason: 'nothing is known about the voice');
    const tone = [EqPoint(125, -2), EqPoint(4000, 3)];
    final studio = factoryValues(FactoryPreset.studio, volume: -25, sample: const VoiceSample('v.wav', tone));
    expect(studio[micEqPointsSetting], const [EqPoint(125, 0.5), EqPoint(4000, 5), EqPoint(8000, 2)]);
    final noisy = factoryValues(FactoryPreset.noisy, volume: -30);
    expect((noisy[micCleanSetting], noisy[micSilenceSetting], noisy[micVolumeSetting]), (40, 100, -30));
    expect(noisy[micCompressorThresholdSetting], -28, reason: 'follows the volume of the voice');
    final clean = factoryValues(FactoryPreset.clean, volume: -25);
    expect((clean[micNoiseWaySetting], clean[micGainWaySetting], clean[micEvenSetting]), (MicWay.off, MicWay.off, 0));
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
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(AppRackModule), findsNWidgets(rackModules.length + 2));
    Finder power(String module) =>
        find.descendant(of: find.widgetWithText(AppRackModule, module), matching: find.byIcon(AppIcons.power));
    expect(power('Cleaning and volume'), findsNothing, reason: 'its parts are turned off one by one');
    await _press(tester, power('Compressor'));
    expect(store.valueOf(micCompressorSetting), isTrue);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('-12 dB'), findsOneWidget);
    expect(find.text('-6 dB'), findsOneWidget, reason: 'the compressor shows its work');

    // The order: a module is dragged by its dots, the first and the last have none.
    expect(find.byType(AppRackGrip), findsNWidgets(rackModules.length - 1));
    final grip = find.descendant(
      of: find.widgetWithText(AppRackModule, 'Compressor'),
      matching: find.byType(AppRackGrip),
    );
    await tester.ensureVisible(grip);
    await tester.pump();
    final drag = await tester.startGesture(tester.getCenter(grip));
    final up = tester.getCenter(find.text('Gate')).dy - tester.getCenter(grip).dy - 10;
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(Offset(0, up / 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    await tester.pumpAndSettle();
    expect(store.valueOf(micOrderSetting), const [
      MicModule.noise,
      MicModule.eq,
      MicModule.voice,
      MicModule.compressor,
      MicModule.gate,
      MicModule.deesser,
    ]);
    await _press(tester, find.text('Restore the order'));
    expect(store.valueOf(micOrderSetting), MicModule.values);

    // The block: the new way, the former one, off.
    await _press(tester, find.text('Cleaning and volume'));
    expect(find.text('Calibrate microphone'), findsNothing);
    await _press(tester, find.text('Former').last);
    expect(store.valueOf(micGainWaySetting), MicWay.former);
    expect(find.text('Calibrate microphone'), findsOneWidget);
    store.set(micDenoiseSetting, true);
    await tester.pump();
    expect(find.textContaining('Two noise removals'), findsOneWidget);
    await _press(tester, find.text('Cleaning and volume'));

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

    final store = c.read(settingsProvider.notifier)..set(micThresholdSetting, -50.0);
    await tester.pump();
    expect(meter().mark, isNull, reason: 'the gate is off');
    store.set(micGateSetting, true);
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

  testWidgets('the page of the voice: a level, its tuning, and the rack in its place', (tester) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = await _settings(tester, mic, tuned: false);
    c.listen(micEffectsProvider, (_, _) {});
    await tester.pump();
    expect((mic.voice.noise, mic.voice.even, mic.voice.gain, mic.voice.target), (18, 0.3, true, -25));
    expect((mic.voice.clicks, mic.voice.declip, mic.voice.silence), (true, true, 0));
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(find.text('Echo cancellation'), findsOneWidget);
    expect(top('VOLUME OF THE VOICE'), lessThan(top('Noise removal')));
    expect(find.text('Silence between words'), findsNothing);
    expect(find.text('Restore as it was'), findsNothing);

    // Without noise removal there is nothing to find clicks with.
    await _press(tester, find.text('Off').first);
    expect((mic.voice.noise, mic.voice.clicks), (0, false));
    expect(find.text('Works together with noise removal.'), findsOneWidget);
    await _press(tester, find.text('Automatic volume'));
    expect(mic.voice.gain, isFalse);
    expect(tester.widget<AppSlider>(find.byType(AppSlider).last).onChanged, isNull);

    // Every level keeps its own.
    await _press(tester, find.text('Maximum'));
    expect((mic.voice.noise, mic.voice.even, mic.voice.silence, mic.voice.gain), (40, 1, 1, true));
    expect(top('Silence between words'), greaterThan(top('Automatic volume')));
    await _press(tester, find.text('Standard'));
    expect(mic.voice.noise, 0);
    await _press(tester, find.text('Restore as it was'));
    expect((mic.voice.noise, mic.voice.gain), (18, true));

    await _press(tester, find.text('None'));
    expect((mic.voice.noise, mic.voice.even, mic.voice.gain, mic.voice.declip), (0, 0, false, false));
    expect(find.text('Noise removal'), findsNothing);
    await _press(tester, find.text('Standard'));

    // Trouble is said on the page.
    mic.state = VoiceState.slow;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.textContaining('cannot keep up'), findsOneWidget);

    // The switch of the extension puts the own rack in place of it, and back.
    c.read(extensionsProvider.notifier).pause(microphoneExtension, on: false);
    await tester.pump();
    expect(find.text('Compression'), findsNothing);
    expect(find.textContaining('Only your own tuning works'), findsOneWidget);
    await _press(tester, find.text('Extensions'));
    await tester.pumpAndSettle();
    await _press(tester, find.byTooltip('Options'));
    await _press(tester, find.text('Open'));
    expect(find.textContaining('Only your own tuning works'), findsOneWidget);
    c.read(extensionsProvider.notifier).pause(microphoneExtension, on: true);
    await tester.pump();
    expect(find.text('Compression'), findsOneWidget);
    await _press(tester, find.text('Notifications'));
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
