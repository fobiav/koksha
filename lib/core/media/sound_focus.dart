// Only one recording is heard at a time: whatever starts stops the one before
// it, be it a clip, a voice message or a song, and a microphone that is being
// recorded stops them all.

import 'package:flutter_riverpod/flutter_riverpod.dart';

class SoundFocus {
  Object? _owner;
  void Function()? _pause;

  /// [owner] starts to play; [pause] is called when something else does.
  void take(Object owner, void Function() pause) {
    if (!identical(_owner, owner)) hush();
    _owner = owner;
    _pause = pause;
  }

  /// [owner] is closed.
  void leave(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    _pause = null;
  }

  /// Silence, for the time of a recording.
  void hush() {
    final pause = _pause;
    _owner = null;
    _pause = null;
    pause?.call();
  }
}

final soundFocusProvider = Provider<SoundFocus>((_) => SoundFocus());
