import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/themes.dart';
import 'hotkey_row.dart';
import 'sound_settings.dart';

/// Settings of a section visible on this platform.
List<Setting<Object>> visibleSettings(SettingsSection section) => [
  for (final s in appSettings)
    if (s.section == section && s.isVisible) s,
];

/// Settings of a section from the registry (those for fine tuning are folded) or
/// a few chosen ones.
class SettingsList extends ConsumerWidget {
  const SettingsList(SettingsSection this.section, {super.key}) : only = const [], enabled = true;
  const SettingsList.only(this.only, {super.key, this.enabled = true}) : section = null;

  final SettingsSection? section;
  final List<Setting<Object>> only;

  /// Whether the chosen ones can be changed now.
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    ref.watch(settingsProvider);
    final chosen = section == null;
    final all = chosen ? [...only.where((s) => s.isVisible)] : visibleSettings(section!);
    Widget rows({required bool advanced}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in all)
          if (chosen || s.advanced == advanced) _row(ref, l, s, enabled: enabled),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        rows(advanced: false),
        if (!chosen && all.any((s) => s.advanced)) _Advanced(() => rows(advanced: true)),
      ],
    );
  }

  static Widget _row(WidgetRef ref, L10n l, Setting<Object> s, {required bool enabled}) {
    final store = ref.read(settingsProvider.notifier);
    return switch (s) {
      ToggleSetting() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.heading?.call(l) case final heading?) ...[
            const AppGap.m(),
            AppText.section(heading),
            const AppGap.xs(),
          ],
          AppCheckbox(
            value: store.valueOf(s),
            label: s.title(l),
            description: s.description?.call(l) ?? '',
            onChanged: enabled ? (v) => store.set(s, v) : null,
          ),
        ],
      ),
      DeviceSetting() => _DeviceSelect(s),
      RangeSetting() => _RangeRow(s, enabled: enabled),
      // Only in the voice rack.
      EqualizerSetting() || OrderSetting() => const SizedBox.shrink(),
      SoundSetting() => SoundRow(s),
      HotkeySetting() => HotkeyRow(s),
      ChoiceSetting() when identical(s, soundThemeSetting) => const SoundThemeRow(),
      ChoiceSetting() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.section(s.title(l)),
            const SizedBox(height: 8),
            if (identical(s, themeSetting))
              const _ThemeCards()
            else if (s.options.any((o) => o.note != null))
              for (final o in s.options)
                AppRadio(
                  value: o.value == store.valueOf(s),
                  label: o.label(l),
                  description: o.note?.call(l),
                  onTap: enabled ? () => store.set(s, o.value) : null,
                )
            else
              AppSelect<Object>(
                value: store.valueOf(s),
                options: [for (final o in s.options) (o.value, o.label(l))],
                onChanged: (v) => store.set(s, v),
              ),
            if (s.description?.call(l) case final note?) ...[const SizedBox(height: 8), AppText.caption(note)],
          ],
        ),
      ),
    };
  }
}

/// Settings most people never need; unfolded only while the page is open.
class _Advanced extends StatefulWidget {
  const _Advanced(this.rows);

  final Widget Function() rows;

  @override
  State<_Advanced> createState() => _AdvancedState();
}

class _AdvancedState extends State<_Advanced> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => AppFold(
    title: L10n.of(context).settingsAdvanced,
    open: _open,
    onToggle: () => setState(() => _open = !_open),
    children: [if (_open) widget.rows()],
  );
}

/// A slider: title, value and explanation.
class _RangeRow extends ConsumerWidget {
  const _RangeRow(this.setting, {required this.enabled});

  final RangeSetting setting;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final value = watchSetting(ref, setting);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: AppText.section(setting.title(l))),
              AppText.caption(setting.format(l, value)),
            ],
          ),
          AppSlider(
            value: value,
            min: setting.min,
            max: setting.max,
            divisions: ((setting.max - setting.min) / setting.step).round(),
            onChanged: enabled ? (v) => ref.read(settingsProvider.notifier).set(setting, v) : null,
          ),
          if (setting.description?.call(l) case final note?) AppText.caption(note),
        ],
      ),
    );
  }
}

/// Microphone, speakers or camera: "Default" and what the system has.
class _DeviceSelect extends ConsumerWidget {
  const _DeviceSelect(this.setting);

  final DeviceSetting setting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final value = watchSetting(ref, setting);
    final devices = [
      for (final d in ref.watch(mediaDevicesProvider).value ?? const <MediaDeviceInfo>[])
        if (d.kind == setting.kind) d,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.section(setting.title(l)),
          const SizedBox(height: 8),
          AppSelect<String>(
            value: value,
            options: [
              ('', l.deviceDefault),
              for (final d in devices) (d.id, d.name),
              if (value.isNotEmpty && !devices.any((d) => d.id == value)) (value, l.deviceMissing),
            ],
            onChanged: (v) => ref.read(settingsProvider.notifier).set(setting, v),
          ),
        ],
      ),
    );
  }
}

class _ThemeCards extends ConsumerWidget {
  const _ThemeCards();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final current = watchSetting(ref, themeSetting);
    return Row(
      spacing: 8,
      children: [
        for (final o in themeSetting.options)
          Expanded(
            child: AppThemeCard(
              label: o.label(l),
              colors: tokensFor(o.value).colors,
              selected: o.value == current,
              onTap: () => ref.read(settingsProvider.notifier).set(themeSetting, o.value),
            ),
          ),
      ],
    );
  }
}
