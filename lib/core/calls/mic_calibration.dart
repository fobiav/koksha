// Microphone calibration: how loud the noise, the voice, the whisper and the
// shout are in every microphone. The automatic gain starts from the right place
// and knows its limits.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../messaging/messaging.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'calls.dart';
import 'microphone.dart';

/// The microphone test: runs while someone watches [micTestProvider].
class MicTest {
  MicTest._(this._ref, this._mic);

  final Ref _ref;
  final Microphone _mic;
  final _level = ValueNotifier<double>(-120);
  late (String, String) _started;

  /// Volume, dB (0 is the maximum).
  ValueListenable<double> get level => _level;

  (String, String) _devices() {
    final s = _ref.read(settingsProvider.notifier);
    return (s.valueOf(microphoneSetting), s.valueOf(speakerSetting));
  }

  Future<void> restart() async {
    final (microphone, speaker) = _started = _devices();
    try {
      await _mic.testStart(microphone: microphone, speaker: speaker);
    } catch (_) {
      // No microphone: the bar stays empty.
      return;
    }
    if (_ref.mounted) _mic.testListen(_ref.read(micListeningProvider));
  }
}

final micTestProvider = Provider.autoDispose<MicTest>((ref) {
  final mic = ref.read(microphoneProvider);
  final test = MicTest._(ref, mic);
  if (!mic.supported) {
    ref.onDispose(test._level.dispose);
    return test;
  }
  final listening = ref.read(micListeningProvider.notifier);
  unawaited(test.restart());
  final poll = Timer.periodic(const Duration(milliseconds: 50), (_) => test._level.value = mic.testLevel());
  // Other devices were chosen: start again.
  ref.listen(settingsProvider, (_, _) {
    if (test._devices() != test._started) unawaited(test.restart());
  });
  ref.onDispose(() {
    poll.cancel();
    test._level.dispose();
    unawaited(mic.testStop());
    // State must not change while the tree is being torn down.
    unawaited(Future(() => listening.set(false)));
  });
  return test;
});

/// Volume of the usual voice, the whisper and the shout, dB; `null` means the
/// step was skipped.
typedef MicVoice = ({double? normal, double? whisper, double? shout});

/// Measured voices: every microphone has its own, stored on the device. An empty
/// entry means the person did not want to calibrate this microphone.
class MicVoices extends Notifier<Map<String, MicVoice>> {
  static const key = 'calls.mic_voices';

  @override
  Map<String, MicVoice> build() {
    try {
      final raw = jsonDecode(ref.watch(settingsBackendProvider).load()[key] ?? '{}') as Map<String, dynamic>;
      double? number(Object? v) => (v as num?)?.toDouble();
      return {
        for (final MapEntry(key: device, value: v) in raw.entries)
          device: (normal: number((v as Map)['normal']), whisper: number(v['whisper']), shout: number(v['shout'])),
      };
    } catch (_) {
      return const {};
    }
  }

  void _save(String device, MicVoice v) {
    state = {...state, device: v};
    final raw = {
      for (final MapEntry(:key, :value) in state.entries)
        key: {'normal': ?value.normal, 'whisper': ?value.whisper, 'shout': ?value.shout},
    };
    unawaited(ref.read(settingsBackendProvider).save(key, jsonEncode(raw)));
  }

  /// Not now: do not offer again for this microphone. What was measured stays.
  void skip(String device) {
    if (!state.containsKey(device)) _save(device, (normal: null, whisper: null, shout: null));
  }

  /// Use the measured voice: the automatic gain is on and starts from it.
  void apply(String device, MicVoice voice) {
    _save(device, voice);
    if (voice.normal case final normal?) {
      final mic = ref.read(microphoneProvider);
      rememberAutoGain(ref, device, mic.gainFor(normal));
      ref.read(settingsProvider.notifier).set(autoGainSetting, true);
    }
  }
}

final micVoicesProvider = NotifierProvider<MicVoices, Map<String, MicVoice>>(MicVoices.new);

/// The microphone (its `id`, empty for the default one) calibration should be
/// offered for: logged in, no call, not calibrated yet.
final calibrationOfferProvider = Provider<String?>((ref) {
  if (!ref.watch(microphoneProvider).supported || ref.watch(clientProvider) == null) return null;
  if (ref.watch(activeCallProvider.select((c) => c != null))) return null;
  final device = readSetting(ref, microphoneSetting);
  return ref.watch(micVoicesProvider).containsKey(device) ? null : device;
});
