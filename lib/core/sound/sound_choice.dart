// What one app sound is set to.

import 'sound_themes.dart';

sealed class SoundChoice {
  const SoundChoice();

  /// To a string for storage and back (`null` if not recognised).
  String encode() => switch (this) {
    SoundAsTheme() => '',
    SoundOff() => 'off',
    SoundOfTheme(:final theme) => 'theme:${theme.name}',
    SoundFile(:final path) => 'file:$path',
  };

  static SoundChoice? decode(String raw) => switch (raw) {
    '' => const SoundAsTheme(),
    'off' => const SoundOff(),
    _ when raw.startsWith('file:') => SoundFile(raw.substring(5)),
    _ when raw.startsWith('theme:') => switch (SoundTheme.values.where((t) => 'theme:${t.name}' == raw).firstOrNull) {
      null => null,
      final t => SoundOfTheme(t),
    },
    _ => null,
  };

  @override
  bool operator ==(Object other) => other is SoundChoice && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

/// Follows the chosen theme.
class SoundAsTheme extends SoundChoice {
  const SoundAsTheme();
}

class SoundOff extends SoundChoice {
  const SoundOff();
}

/// From this theme whatever the chosen one is.
class SoundOfTheme extends SoundChoice {
  const SoundOfTheme(this.theme);
  final SoundTheme theme;
}

/// The person's own file.
class SoundFile extends SoundChoice {
  const SoundFile(this.path);
  final String path;

  String get name => path.split(RegExp(r'[/\\]')).last;
}
