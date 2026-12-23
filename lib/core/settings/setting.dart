// Description of a setting. The settings screen and saving are built from these
// descriptions: a new setting is one entry in the registry.

import '../../l10n/l10n.dart';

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
  calls,
  desktop,
  storage,
  connection;

  String label(L10n l) => switch (this) {
    SettingsSection.appearance => l.settingsSectionAppearance,
    SettingsSection.notifications => l.settingsSectionNotifications,
    SettingsSection.calls => l.settingsSectionCalls,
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
    super.description,
    super.visible,
  });

  final double min;
  final double max;

  /// The value shown next to the title; the slider step is one.
  final String Function(L10n l10n, double value) format;

  /// While this setting is on, the slider has no effect.
  final ToggleSetting? disabledBy;

  @override
  String encode(double value) => value.toString();

  @override
  double? decode(String raw) => double.tryParse(raw)?.clamp(min, max).toDouble();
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
