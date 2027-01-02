// Description of a setting. The settings screen and saving are built from these
// descriptions: a new setting is one entry in the registry.

import '../../l10n/l10n.dart';
import '../../ui/kit/kit.dart' show DrawTool, EqPoint;
import '../sound/sound_choice.dart';
import '../sound/sound_themes.dart' show AppSound;
import 'hotkey.dart';

/// An option of a choice setting.
class SettingOption<T> {
  const SettingOption(this.value, this.label, {this.note});
  final T value;
  final String Function(L10n l10n) label;

  /// What it means. Options with notes are all seen at once.
  final String Function(L10n l10n)? note;
}

/// A section of the settings screen.
enum SettingsSection {
  appearance,
  notifications,
  privacy,
  sounds,
  calls,
  camera,
  stream,
  hotkeys,
  desktop,
  storage,
  voiceMessages,
  connection;

  String label(L10n l) => switch (this) {
    SettingsSection.appearance => l.settingsSectionAppearance,
    SettingsSection.notifications => l.settingsSectionNotifications,
    SettingsSection.privacy => l.privacyTitle,
    SettingsSection.sounds => l.settingsSectionSounds,
    SettingsSection.calls => l.settingsSectionCalls,
    SettingsSection.camera => l.settingCamera,
    SettingsSection.stream => l.settingsSectionStream,
    SettingsSection.hotkeys => l.settingsSectionHotkeys,
    SettingsSection.desktop => l.settingsSectionDesktop,
    SettingsSection.storage => l.settingsSectionStorage,
    SettingsSection.voiceMessages => l.settingsSectionVoiceMessages,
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
    this.heading,
    super.description,
    super.visible,
    super.advanced,
  });

  /// Over the first one of a group.
  final String Function(L10n l10n)? heading;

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
    this.step = 1,
    this.ratio = false,
    super.description,
    super.visible,
    super.advanced,
  });

  final double min;
  final double max;

  /// The value shown next to the title.
  final String Function(L10n l10n, double value) format;

  final double step;

  /// Equal turns multiply the value (time and frequency) instead of adding to it.
  final bool ratio;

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
    super.visible,
    super.advanced,
  }) : super(defaultValue: const []);

  /// As many as the core takes (`EQ_MAX`).
  static const maxPoints = 8;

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

/// The order of things that can be moved: every one of them once.
class OrderSetting<T extends Enum> extends Setting<List<T>> {
  const OrderSetting({required super.key, required super.section, required super.title, required super.defaultValue});

  @override
  String encode(List<T> value) => [for (final v in value) v.name].join(',');

  @override
  List<T>? decode(String raw) {
    final names = raw.split(',');
    final out = [for (final n in names) ...defaultValue.where((v) => v.name == n)];
    return names.length == out.length && out.length == defaultValue.length && out.toSet().length == out.length
        ? out
        : null;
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

/// Groups of hotkeys in settings, in display order.
enum HotkeyGroup { voice, stream, drawing, system }

/// What a hotkey does.
sealed class HotkeyAction {
  const HotkeyAction(this.group);

  final HotkeyGroup group;
}

/// My microphone. Held, it is the other way round until released: a microphone
/// that is off works while the key is held.
class MicrophoneKey extends HotkeyAction {
  const MicrophoneKey() : super(HotkeyGroup.voice);
}

/// The microphone and the sound of the call together.
class DeafenKey extends HotkeyAction {
  const DeafenKey() : super(HotkeyGroup.voice);
}

/// Begin or end my stream.
class StreamKey extends HotkeyAction {
  const StreamKey() : super(HotkeyGroup.stream);
}

/// The picture or the sound of my stream.
class StreamPictureKey extends HotkeyAction {
  const StreamPictureKey() : super(HotkeyGroup.stream);
}

class StreamSoundKey extends HotkeyAction {
  const StreamSoundKey() : super(HotkeyGroup.stream);
}

/// The status "Do not disturb": no notifications.
class QuietKey extends HotkeyAction {
  const QuietKey() : super(HotkeyGroup.system);
}

/// Show or hide the window of the app.
class WindowKey extends HotkeyAction {
  const WindowKey() : super(HotkeyGroup.system);
}

/// Drawing on what is in front of me: a stream, the whiteboard, my own screen.
class DrawModeKey extends HotkeyAction {
  const DrawModeKey() : super(HotkeyGroup.drawing);
}

class DrawBoardKey extends HotkeyAction {
  const DrawBoardKey() : super(HotkeyGroup.drawing);
}

class DrawToolKey extends HotkeyAction {
  const DrawToolKey(this.tool) : super(HotkeyGroup.drawing);

  final DrawTool tool;
}

/// A key for an action: empty until the person chooses one.
class HotkeySetting extends Setting<Hotkey> {
  const HotkeySetting(this.action, {required super.key, required super.title, super.visible})
    : super(section: SettingsSection.hotkeys, defaultValue: const Hotkey());

  final HotkeyAction action;

  bool get holdable => switch (action) {
    // Text is typed after a click, a held key would get in the way.
    DrawToolKey(:final tool) => tool != DrawTool.text,
    DrawModeKey() || DrawBoardKey() || MicrophoneKey() => true,
    _ => false,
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
