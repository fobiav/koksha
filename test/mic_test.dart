// Threshold, gain and microphone test.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/calls/calls.dart';
import 'package:koksha/core/calls/microphone.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/platform.dart';
import 'package:koksha/core/settings/settings_registry.dart';
import 'package:koksha/core/settings/settings_store.dart';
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
    expect((mic.effects!.gateDb, mic.effects!.gainDb, mic.effects!.highPass), (null, 0.0, true));
    final store = c.read(settingsProvider.notifier);
    store.set(micGainSetting, 6.0);
    store.set(micThresholdSetting, -40.0);
    await c.pump();
    expect((mic.effects!.gateDb, mic.effects!.gainDb), (null, 6.0), reason: 'sensitivity is automatic: no threshold');
    store.set(micAutoSetting, false);
    await c.pump();
    expect((mic.effects!.gateDb, mic.effects!.gainDb), (-40.0, 6.0));
    expect(micThresholdSetting.decode('-500'), -70);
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
    expect(mic.attached, 1);
    expect(c.read(activeCallProvider)?.micOn, isTrue);

    c.read(micListeningProvider.notifier).set(true);
    await Future<void>.delayed(Duration.zero);
    expect(mic.listening, isTrue);
    expect(c.read(activeCallProvider)?.micOn, isFalse);
    c.read(micListeningProvider.notifier).set(false);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(activeCallProvider)?.micOn, isTrue);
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
    expect(slider(0).onChanged, isNull, reason: 'the threshold does not work while sensitivity is automatic');

    final store = c.read(settingsProvider.notifier);
    store.set(micAutoSetting, false);
    await tester.pump();
    expect(meter().mark, closeTo(20 / 70, 0.001));
    expect(slider(0).onChanged, isNotNull);
    expect(find.text('-50 dB', skipOffstage: false), findsOneWidget);

    store.set(microphoneSetting, 'usb');
    await tester.pump();
    await tester.pump();
    expect(mic.started.last, ('usb', ''));

    await tester.tap(find.text('Hear myself'));
    await tester.pump();
    expect(mic.listening, isTrue);
    expect(find.text('Stop'), findsOneWidget);

    // Left the page: the microphone is released.
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(mic.stopped, 1);
    expect(mic.listening, isFalse);
  });
}
