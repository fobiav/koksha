// Own microphone and sound: whether they are on. They live outside calls too:
// at the bottom of the "Servers" tab they can be turned off in advance, and the
// call starts that way.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import '../sound/sounds.dart';
import 'microphone.dart' show MicListen, micListeningProvider;

class SelfAudio {
  const SelfAudio({this.mic = true, this.deafened = false});

  final bool mic;

  /// Call sound is off: I hear nobody.
  final bool deafened;
}

class SelfAudioController extends Notifier<SelfAudio> {
  /// Whether the microphone was on before the sound was turned off; `null` if
  /// it was switched separately afterwards and there is nothing to restore.
  bool? _micBefore;

  @override
  SelfAudio build() => const SelfAudio();

  void toggleMic() {
    // "Hear myself" keeps the microphone off: turning it on ends the listening.
    if (state.mic && ref.read(micListeningProvider) == MicListen.alone) {
      ref.read(micListeningProvider.notifier).set(MicListen.off);
      _click(true);
      return;
    }
    _micBefore = null;
    state = SelfAudio(mic: !state.mic, deafened: state.deafened);
    _click(state.mic);
  }

  /// Turn the sound off together with the microphone; turning it on restores
  /// the microphone.
  void toggleDeafen() {
    if (state.deafened) {
      state = SelfAudio(mic: _micBefore ?? state.mic);
      _micBefore = null;
    } else {
      _micBefore = state.mic;
      state = const SelfAudio(mic: false, deafened: true);
    }
    _click(!state.deafened);
  }

  void _click(bool on) {
    if (!ref.read(settingsProvider.notifier).valueOf(callSoundsSetting)) return;
    ref.read(soundPlayerProvider).play(on ? AppSound.switchOn : AppSound.switchOff);
  }
}

/// Whether a call hears my microphone, as far as it depends on me: it does not
/// while I listen to myself alone.
final micOpenProvider = Provider<bool>(
  (ref) => ref.watch(selfAudioProvider.select((s) => s.mic)) && ref.watch(micListeningProvider) != MicListen.alone,
);

final selfAudioProvider = NotifierProvider<SelfAudioController, SelfAudio>(SelfAudioController.new);
