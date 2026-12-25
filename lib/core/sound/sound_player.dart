import 'sound_themes.dart';

/// Sound player; a fake in tests.
abstract interface class SoundPlayer {
  void play(AppSound sound);

  /// Play in a loop until turned off.
  void loop(AppSound sound, bool on);

  /// Once, for listening in settings; stops the previous one.
  void preview(AppSound sound);
}
