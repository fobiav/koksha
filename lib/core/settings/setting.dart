// Description of a setting. The settings screen and saving are built from these
// descriptions: a new setting is one entry in the registry.

import '../../l10n/l10n.dart';
import '../../ui/kit/kit.dart' show DrawTool, EqPoint;
import '../sound/sound_choice.dart';
import '../sound/sound_themes.dart' show AppSound;
import 'hotkey.dart';

/// An option of a choice setting.
class SettingOption<T> {
  const SettingOption(this.value, this.label);
  final T value;
  final String Function(L10n l10n) label;
}

/// A section of the settings screen.
enum SettingsSection {
  appearance,
  notifications,
  sounds,
  calls,
  hotkeys,
  desktop,
  storage,
  connection;

  String label(L10n l) => switch (this) {
    SettingsSection.appearance => l.settingsSectionAppearance,
    SettingsSection.notifications => l.settingsSectionNotifications,
    SettingsSection.sounds => l.settingsSectionSounds,
    SettingsSection.calls => l.settingsSectionCalls,
    SettingsSection.hotkeys => l.settingsSectionHotkeys,
    SettingsSection.desktop => l.settingsSectionDesktop,
    SettingsSection.storage => l.settingsSectionStorage,
    SettingsSection.connection => l.settingsSectionConnection,
  };
}

/// What all settings have in common. There are few kinds and the screen knows
/// each (`switch` over a sealed class), so a new kind is a new subclass here
/// and one branch in the settings screen.
sealed class Setting<T extends Object> {
  const Setting({
    required this.key,
    required this.section,
    required this.title,
    required this.defaultValue,
    this.description,
    this.visible,
    this.advanced = false,
  });

  /// Key for storage and syncing between devices.
  final String key;
  final SettingsSection section;
  final String Function(L10n l10n) title;
  final String Function(L10n l10n)? description;
  final T defaultValue;

  /// Whether to show the setting on this platform (`null` means always).
  final bool Function()? visible;

  bool get isVisible => visible?.call() ?? true;

  /// For fine tuning: folded away under the usual settings of the section.
  final bool advanced;

  /// Value to a string for storage and back (`null` if not recognised).
  String encode(T value);
  T? decode(String raw);
}

/// A setting with a choice of options.
class ChoiceSetting<T extends Object> extends Setting<T> {
  const ChoiceSetting({
    required super.key,
    required super.section,
    required super.title,
    required super.defaultValue,
    required this.options,
    super.description,
    super.visible,
    super.advanced,
  });

  final List<SettingOption<T>> options;

  @override
  String encode(T value) => value is Enum ? value.name : value.toString();

  @override
  T? decode(String raw) {
    for (final o in options) {
      if (encode(o.value) == raw) return o.value;
    }
    return null;
  }
}

/// An on/off setting.
class ToggleSetting extends Setting<bool> {
  const ToggleSetting({
    required super.key,
    required super.section,
    required super.title,
    required super.defaultValue,
    super.description,
    super.visible,
    super.advanced,
  });

  @override
  String encode(bool value) => value ? '1' : '0';

  @override
  bool? decode(String raw) => switch (raw) {
    '1' => true,
    '0' => false,
    _ => null,
  };
}

/// A number within limits: a slider.
class RangeSetting extends Setting<double> {
  const RangeSetting({
    required super.key,
    required super.section,
    required super.title,
    required super.defaultValue,
    required this.min,
    required this.max,
    required this.format,
    this.disabledBy,
    this.enabledBy,
    super.description,
    super.visible,
    super.advanced,
  });

  final double min;
  final double max;

  /// The value shown next to the title; the slider step is one.
  final String Function(L10n l10n, double value) format;

  /// While this setting is on, the slider has no effect.
  final ToggleSetting? disabledBy;

  /// While this setting is off, the slider has no effect.
  final ToggleSetting? enabledBy;

  @override
  String encode(double value) => value.toString();

  @override
  double? decode(String raw) => double.tryParse(raw)?.clamp(min, max).toDouble();
}

/// Points of the microphone equalizer: a graph with live sound.
class EqualizerSetting extends Setting<List<EqPoint>> {
  const EqualizerSetting({
    required super.key,
    required super.section,
    required super.title,
    required this.enabledBy,
    super.visible,
    super.advanced,
  }) : super(defaultValue: const []);

  /// As many as the core takes (`EQ_MAX`).
  static const maxPoints = 8;

  final ToggleSetting enabledBy;

  @override
  String encode(List<EqPoint> value) => [for (final p in value) '${p.hz}:${p.gain}:${p.q}'].join(',');

  @override
  List<EqPoint>? decode(String raw) {
    if (raw.isEmpty) return const [];
    final out = <EqPoint>[];
    for (final part in raw.split(',').take(maxPoints)) {
      final n = [for (final v in part.split(':')) double.tryParse(v)];
      if (n case [final hz?, final gain?, final q?]) {
        out.add(
          EqPoint(
            hz.clamp(20, 20000).toDouble(),
            gain.clamp(EqPoint.minGain, EqPoint.maxGain).toDouble(),
            q.clamp(EqPoint.minQ, EqPoint.maxQ).toDouble(),
          ),
        );
      } else {
        return null;
      }
    }
    return out;
  }
}

/// What one app sound is: as in the theme, from another one, an own file.
class SoundSetting extends Setting<SoundChoice> {
  SoundSetting(this.sound, {required super.title})
    : super(key: 'sounds.${sound.name}', section: SettingsSection.sounds, defaultValue: const SoundAsTheme());

  final AppSound sound;

  @override
  String encode(SoundChoice value) => value.encode();

  @override
  SoundChoice? decode(String raw) => SoundChoice.decode(raw);
}

/// What a hotkey does.
sealed class HotkeyAction {
  const HotkeyAction();
}

/// Drawing on what is in front of me: a stream, the whiteboard, my own screen.
class DrawModeKey extends HotkeyAction {
  const DrawModeKey();
}

class DrawBoardKey extends HotkeyAction {
  const DrawBoardKey();
}

class DrawToolKey extends HotkeyAction {
  const DrawToolKey(this.tool);

  final DrawTool tool;
}

/// A key for an action: empty until the person chooses one.
class HotkeySetting extends Setting<Hotkey> {
  const HotkeySetting(this.action, {required super.key, required super.title, super.visible})
    : super(section: SettingsSection.hotkeys, defaultValue: const Hotkey());

  final HotkeyAction action;

  /// Text is typed after a click, a held key would get in the way.
  bool get holdable => switch (action) {
    DrawToolKey(tool: DrawTool.text) => false,
    _ => true,
  };

  @override
  String encode(Hotkey value) => value.encode();

  @override
  Hotkey? decode(String raw) => Hotkey.decode(raw);
}

/// Kind of a call device.
enum MediaKind { microphone, speaker, camera }

/// Choice of a device: the list comes from the system, its `id` is stored
/// (empty means the default device). A disconnected device keeps the choice.
class DeviceSetting extends Setting<String> {
  const DeviceSetting({
    required super.key,
    required super.section,
    required super.title,
    required this.kind,
    super.visible,
  }) : super(defaultValue: '');

  final MediaKind kind;

  @override
  String encode(String value) => value;

  @override
  String? decode(String raw) => raw;
}
