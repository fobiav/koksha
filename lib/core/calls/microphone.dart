// Filters, sensitivity threshold, gain and microphone test ("Hear myself"). The core
// processes the sound (`rust/src/mic`), only on Windows so far.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show EqPoint, FrequencyView;
import '../platform.dart';
import '../rust/bridge/api/mic.dart' as bridge;
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';

/// What to do with the microphone sound.
class MicEffects {
  const MicEffects({
    this.gateDb,
    this.gainDb = 0,
    this.lowCut,
    this.eq = const [],
    this.autoGain = false,
    this.compress,
    this.limiter,
  });

  /// Threshold, dB; `null` means the microphone is always open.
  final double? gateDb;
  final double gainDb;

  /// Low cut: from which frequency and how sharply (dB per octave).
  final ({double hz, int slope})? lowCut;

  /// Equalizer points.
  final List<EqPoint> eq;
  final bool autoGain;

  /// How strongly to compress the volume, 1…10; `null` means no compression.
  final double? compress;

  /// Never louder than `ceiling`, dB; recovers in about `release` ms.
  final ({double ceiling, double release})? limiter;
}

/// The microphone in the core (a fake in tests).
abstract interface class Microphone {
  bool get supported;

  /// Takes effect at once, in a call and in the test.
  void setEffects(MicEffects effects);

  /// What the automatic gain settled on, dB; remembered for every microphone.
  double autoGain();
  void setAutoGain(double db);

  /// Do not let the system and other programs move the microphone volume.
  void holdVolume(bool on);

  /// Attach processing to the call microphone (after connecting to it).
  bool attach();

  Future<void> testStart({required String microphone, required String speaker});
  void testListen(bool on);

  /// Volume since the last call, dB (0 is the maximum).
  double testLevel();

  /// The sound of the test by frequency, right now, without the curve.
  FrequencyView testSpectrum();

  /// How the low cut and the equalizer change every frequency, dB.
  List<double> response();
  Future<void> testStop();
}

class RustMicrophone implements Microphone {
  const RustMicrophone();

  @override
  bool get supported => isWindows && bridge.micSupported();

  @override
  void setEffects(MicEffects e) => bridge.micSet(
    options: bridge.MicOptions(
      gateDb: e.gateDb,
      gainDb: e.gainDb,
      lowCut: switch (e.lowCut) {
        final c? => bridge.MicLowCut(hz: c.hz, slope: c.slope),
        null => null,
      },
      eq: [for (final p in e.eq) bridge.MicBand(hz: p.hz, gainDb: p.gain, q: p.q)],
      autoGain: e.autoGain,
      compress: e.compress,
      limiter: switch (e.limiter) {
        final l? => bridge.MicLimiter(ceilingDb: l.ceiling, releaseMs: l.release),
        null => null,
      },
    ),
  );

  @override
  double autoGain() => bridge.micAutoGain();

  @override
  void setAutoGain(double db) => bridge.micSetAutoGain(db: db);

  @override
  void holdVolume(bool on) => bridge.micHoldVolume(enabled: on);

  @override
  bool attach() => bridge.micAttach();

  @override
  Future<void> testStart({required String microphone, required String speaker}) =>
      bridge.micTestStart(microphone: microphone, speaker: speaker);

  @override
  void testListen(bool on) => bridge.micTestListen(enabled: on);

  @override
  double testLevel() => bridge.micTestLevel();

  @override
  FrequencyView testSpectrum() {
    final s = bridge.micTestSpectrum();
    return FrequencyView(sound: s.before, result: s.after);
  }

  @override
  List<double> response() => bridge.micResponse();

  @override
  Future<void> testStop() => bridge.micTestStop();
}

final microphoneProvider = Provider<Microphone>((ref) => const RustMicrophone());

/// Keeps the processing in the core equal to the settings; lives as long as the
/// app runs.
final micEffectsProvider = Provider<void>((ref) {
  final gate = !readSetting(ref, micAutoSetting);
  final threshold = readSetting(ref, micThresholdSetting);
  final compress = readSetting(ref, micCompressSetting);
  final effects = MicEffects(
    gateDb: gate ? threshold : null,
    gainDb: readSetting(ref, micGainSetting),
    lowCut: readSetting(ref, highPassSetting)
        ? (hz: readSetting(ref, highPassHzSetting), slope: readSetting(ref, highPassSlopeSetting))
        : null,
    eq: readSetting(ref, micEqSetting) ? readSetting(ref, micEqPointsSetting) : const [],
    autoGain: readSetting(ref, autoGainSetting),
    compress: compress < 1 ? null : compress,
    limiter: readSetting(ref, micLimiterSetting)
        ? (ceiling: readSetting(ref, micLimiterLevelSetting), release: readSetting(ref, micLimiterReleaseSetting))
        : null,
  );
  final mic = ref.read(microphoneProvider);
  if (mic.supported) mic.setEffects(effects);
});

/// Remembers what the automatic gain settled on for every microphone: a new
/// call starts with the right volume. Lives as long as the app runs.
final micMemoryProvider = Provider<void>((ref) {
  const key = 'calls.mic_learned';
  final mic = ref.read(microphoneProvider);
  final device = readSetting(ref, microphoneSetting);
  if (!mic.supported || !readSetting(ref, autoGainSetting)) return;
  final store = ref.read(settingsBackendProvider);
  Map<String, Object?> load() {
    try {
      return jsonDecode(store.load()[key] ?? '{}') as Map<String, Object?>;
    } catch (_) {
      return {};
    }
  }

  var last = (load()[device] as num?)?.toDouble() ?? 0;
  mic.setAutoGain(last);
  void save() {
    final now = mic.autoGain();
    if ((now - last).abs() < 0.5) return;
    last = now;
    unawaited(store.save(key, jsonEncode({...load(), device: now})));
  }

  final timer = Timer.periodic(const Duration(seconds: 15), (_) => save());
  ref.onDispose(() {
    timer.cancel();
    save();
  });
});

/// Whether "Hear myself" is on: the call does not hear me meanwhile.
class MicListening extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) {
    // The page may close together with the whole app.
    if (!ref.mounted || state == on) return;
    ref.read(microphoneProvider).testListen(on);
    state = on;
  }
}

final micListeningProvider = NotifierProvider<MicListening, bool>(MicListening.new);
