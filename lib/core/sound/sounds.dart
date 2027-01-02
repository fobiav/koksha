// Playing app sounds the way they are chosen in settings: the theme, another
// theme or an own file for one sound, or silence.

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../feel/feel.dart';
import '../platform.dart';
import '../settings/setting.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'sound_choice.dart';
import 'sound_player.dart';
import 'sound_themes.dart';
import 'tones.dart';

export 'sound_choice.dart';
export 'sound_player.dart';
export 'sound_themes.dart';
export 'tones.dart' show Tone, tonesWav;

class AudioSoundPlayer implements SoundPlayer {
  AudioSoundPlayer(this.choice, this.volume);

  /// What to play: a theme (never "as in the theme"), a file or nothing.
  final SoundChoice Function(AppSound sound) choice;

  /// 0…2, one is the ordinary volume.
  final double Function() volume;

  /// A long own file does not play to the end on every message.
  static const _longest = Duration(seconds: 10);

  final _players = <Object, AudioPlayer>{};
  final _cuts = <Object, Timer>{};

  @override
  void play(AppSound sound) => unawaited(_play(sound, sound, ReleaseMode.stop));

  @override
  void loop(AppSound sound, bool on) => unawaited(on ? _play(sound, sound, ReleaseMode.loop) : _stop(sound));

  static const _preview = 'preview';

  static final _asNotification = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.notification,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  @override
  void preview(AppSound sound) => unawaited(_play(_preview, sound, ReleaseMode.stop));

  Future<void> _play(Object key, AppSound sound, ReleaseMode mode) async {
    _cuts.remove(key)?.cancel();
    try {
      final v = volume();
      final (source, level) = switch (choice(sound)) {
        SoundFile(:final path) => (DeviceFileSource(path) as Source, v / 2),
        SoundOfTheme(:final theme) => (
          BytesSource(
            tonesWav(melodyOf(theme, sound).tones, period: melodyOf(theme, sound).period, gain: v),
            mimeType: 'audio/wav',
          ),
          1.0,
        ),
        SoundOff() || SoundAsTheme() => (null, 0.0),
      };
      if (source == null || v == 0) return await _stop(key);
      final p = _players.putIfAbsent(key, AudioPlayer.new);
      await p.stop();
      await p.setReleaseMode(mode);
      // On a phone a message is as loud as its notifications, and silent with them.
      if (isAndroid && sound == AppSound.message) await p.setAudioContext(_asNotification);
      // It could have been turned off while being prepared.
      if (_players[key] != p) return;
      await p.play(source, volume: min(1, level));
      if (mode == ReleaseMode.stop && source is DeviceFileSource) {
        _cuts[key] = Timer(_longest, () => unawaited(_stop(key)));
      }
    } catch (_) {
      // No output device or the file is gone: stay without sound.
    }
  }

  Future<void> _stop(Object key) async {
    try {
      await _players.remove(key)?.dispose();
    } catch (_) {
      // Already closed.
    }
  }
}

/// The sounds as they are chosen in settings, see [soundPlayerProvider].
final usualSoundPlayerProvider = Provider<SoundPlayer>((ref) {
  T valueOf<T extends Object>(Setting<T> s) => ref.read(settingsProvider.notifier).valueOf(s);
  return AudioSoundPlayer((sound) {
    final own = valueOf(soundSettings[sound]!);
    return own is SoundAsTheme ? SoundOfTheme(valueOf(soundThemeSetting)) : own;
  }, () => valueOf(soundVolumeSetting) / 100);
});

/// Plays the sounds of the app: an extension may answer some of them itself.
final soundPlayerProvider = Provider<SoundPlayer>(
  (ref) =>
      FeelPlayer(ref.watch(usualSoundPlayerProvider), () => ref.read(feelProvider), () => ref.read(feelSoundsProvider)),
);

/// What the system can play on every platform.
const ownSoundTypes = ['mp3', 'wav', 'm4a', 'aac', 'flac'];

/// Largest own sound, bytes.
const ownSoundMax = 10 * 1024 * 1024;

/// Folder of own sounds; a temporary one in tests.
final ownSoundsDirProvider = Provider<Future<Directory> Function()>(
  (ref) =>
      () async => Directory('${(await getApplicationSupportDirectory()).path}${Platform.pathSeparator}sounds'),
);

/// Changing the sounds.
class SoundSettings {
  SoundSettings(this._ref);

  final Ref _ref;

  SettingsStore get _store => _ref.read(settingsProvider.notifier);

  /// The whole theme: every sound follows it again, except own files.
  void setTheme(SoundTheme theme) {
    _store.set(soundThemeSetting, theme);
    for (final s in soundSettings.values) {
      if (_store.valueOf(s) is! SoundFile) _store.set(s, const SoundAsTheme());
    }
  }

  void set(AppSound sound, SoundChoice choice) => _store.set(soundSettings[sound]!, choice);

  /// Copies the file into the app folder, so the original can be moved or
  /// deleted. `false`: it is too large.
  Future<bool> setFile(AppSound sound, String path) async {
    final source = File(path);
    if (await source.length() > ownSoundMax) return false;
    final dir = await _ref.read(ownSoundsDirProvider)();
    // A folder for each sound: the file keeps its name for the settings.
    final folder = Directory('${dir.path}${Platform.pathSeparator}${sound.name}');
    await folder.create(recursive: true);
    final name = path.split(RegExp(r'[/\\]')).last;
    final copy = '${folder.path}${Platform.pathSeparator}$name';
    if (copy != source.path) await source.copy(copy);
    await for (final f in folder.list()) {
      // The previous one may still be playing.
      if (f is File && f.path != copy) await f.delete().then((_) {}, onError: (Object _) {});
    }
    set(sound, SoundFile(copy));
    return true;
  }
}

final soundSettingsProvider = Provider<SoundSettings>(SoundSettings.new);
