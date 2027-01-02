import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/custom_theme.dart';
import '../../../ui/theme/themes.dart';
import '../../../ui/theme/tokens.dart';
import '../../contacts/ui/avatar_picker.dart';
import 'settings_list.dart';
import 'theme_editor.dart';

/// Names of the ready gradients in the order of [backdropGradients].
List<String> _gradientNames(L10n l) => [
  l.gradAccent,
  l.gradSunset,
  l.gradSea,
  l.gradFire,
  l.gradNeon,
  l.gradSummer,
  l.gradGraphite,
  l.gradPeach,
];

/// The "Appearance" page: theme, accent, chat background, font, sizes and the
/// editor of all colours. Everything changes at once.
class AppearancePanel extends ConsumerWidget {
  const AppearancePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final custom = ref.watch(customThemeProvider);
    final store = ref.read(customThemeProvider.notifier);
    final base = tokensFor(watchSetting(ref, themeSetting));
    final textSize = custom.textScale * CustomTheme.baseTextSize;

    Widget title(String text) =>
        Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: AppText.section(text));
    Widget range(double value, double min, double max, String label, ValueChanged<double> onChanged) => AppSliderLine(
      slider: AppSlider(value: value, min: min, max: max, divisions: (max - min).round(), onChanged: onChanged),
      text: label,
      textWidth: 56,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsList(SettingsSection.appearance),
        AppText.section(l.accentTitle),
        const SizedBox(height: 8),
        _ColorChoice(
          title: l.accentTitle,
          value: custom.color('accent'),
          current: t.colors.accent,
          standard: [base.colors.accent, accentPresets[1]],
          standardName: l.accentDefault,
          presets: accentPresets,
          apply: (theme, c) => theme.withColor('accent', c),
        ),
        title(l.backdropTitle),
        _Backdrops(custom: custom),
        title(l.callBackdropTitle),
        _BackColor(
          name: 'stage',
          title: l.callBackdropTitle,
          value: custom.color('stage'),
          current: t.colors.stage,
          standard: AppColors.stageOf(t.colors.chatBackground),
        ),
        title(l.fontTitle),
        AppSelect<String?>(
          value: custom.font,
          options: [(null, l.fontSystem), for (final f in appFonts) (f, f)],
          onChanged: (f) => store.set(custom.withFont(f)),
        ),
        title(l.themeTextScale),
        range(
          textSize,
          CustomTheme.minTextSize,
          CustomTheme.maxTextSize,
          l.pixels(textSize.round()),
          (v) => store.set(custom.withTextScale(v.round() / CustomTheme.baseTextSize)),
        ),
        title(l.bubbleRadiusTitle),
        range(
          t.radii.bubble,
          CustomTheme.minBubbleRadius,
          CustomTheme.maxBubbleRadius,
          l.pixels(t.radii.bubble.round()),
          (v) => store.set(custom.withBubbleRadius(v.roundToDouble())),
        ),
        const AppGap.m(),
        AppCheckbox(
          value: custom.compact,
          label: l.compactTitle,
          description: l.compactHint,
          onChanged: (v) => store.set(custom.withCompact(v)),
        ),
        const AppGap.s(),
        AppText.caption(l.appearanceHint),
        const AppGap.m(),
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: l.appearanceReset,
            variant: AppButtonVariant.ghost,
            onPressed: () {
              ref.read(settingsProvider.notifier).set(themeSetting, themeSetting.defaultValue);
              store.set(const CustomTheme());
            },
          ),
        ),
        const AppGap.m(),
        const ThemeEditorCard(),
      ],
    );
  }
}

class _Backdrops extends ConsumerWidget {
  const _Backdrops({required this.custom});

  final CustomTheme custom;

  /// The picture is copied to the app data: the original file may be deleted.
  Future<void> _pickImage(BuildContext context, WidgetRef ref) async {
    try {
      final bytes = await ref.read(imagePickProvider)();
      if (bytes == null) return;
      final dir = Directory('${await ref.read(dataDirProvider.future)}${Platform.pathSeparator}backdrop');
      // A new name, so the new picture is shown instead of the previous one
      // from memory.
      if (dir.existsSync()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
      final file = File('${dir.path}${Platform.pathSeparator}${DateTime.now().millisecondsSinceEpoch}');
      await file.writeAsBytes(bytes);
      _set(ref, ChatBackdropKind.image, image: file.path);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  void _set(WidgetRef ref, ChatBackdropKind kind, {String? image}) {
    final now = ref.read(customThemeProvider);
    ref.read(customThemeProvider.notifier).set(now.withBackdrop(now.backdrop.copyWith(kind: kind, image: image)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final b = custom.backdrop;
    final store = ref.read(customThemeProvider.notifier);
    final standard = tokensFor(watchSetting(ref, themeSetting)).colors.chatBackground;
    final pattern = b.kind == ChatBackdropKind.dots || b.kind == ChatBackdropKind.waves;
    final standardMark = b.kind == ChatBackdropKind.dots ? t.colors.text : t.colors.accent;
    final markStrength = b.markStrength ?? ChatBackdrop.defaultMarkStrength(b.kind);
    Widget strength(double value, double min, ValueChanged<double> onChanged) => AppSliderLine(
      slider: AppSlider(value: value, min: min, max: ChatBackdrop.maxStrength, onChanged: onChanged),
      text: l.percent((value * 100).round()),
      textWidth: 56,
    );
    final labels = {
      ChatBackdropKind.gradient: l.backdropGradient,
      ChatBackdropKind.plain: l.backdropPlain,
      ChatBackdropKind.dots: l.backdropDots,
      ChatBackdropKind.waves: l.backdropWaves,
      ChatBackdropKind.image: l.backdropImage,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 8,
          children: [
            for (final kind in ChatBackdropKind.values)
              Expanded(
                child: AppBackdropCard(
                  label: labels[kind]!,
                  preview: kind == ChatBackdropKind.image && b.image == null
                      ? const AppImagePlaceholder()
                      : AppBackdropPreview(backdrop: b.copyWith(kind: kind)),
                  selected: b.kind == kind,
                  onTap: () =>
                      kind == ChatBackdropKind.image && b.image == null ? _pickImage(context, ref) : _set(ref, kind),
                ),
              ),
          ],
        ),
        if (b.kind == ChatBackdropKind.image) ...[
          const AppGap.s(),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(label: l.backdropPickOther, onPressed: () => _pickImage(context, ref)),
          ),
        ],
        if (b.kind != ChatBackdropKind.image) ...[
          const AppGap.m(),
          AppText.section(l.backdropColor),
          const AppGap.s(),
          _BackColor(
            name: 'chatBackground',
            title: l.backdropColor,
            value: custom.color('chatBackground'),
            current: t.colors.chatBackground,
            standard: standard,
          ),
        ],
        if (pattern) ...[
          const AppGap.m(),
          AppText.section(b.kind == ChatBackdropKind.dots ? l.backdropDotsColor : l.backdropWavesColor),
          const AppGap.s(),
          _ColorChoice(
            title: b.kind == ChatBackdropKind.dots ? l.backdropDotsColor : l.backdropWavesColor,
            value: b.mark,
            current: b.mark ?? standardMark,
            standard: [standardMark],
            standardName: l.backdropLikeTheme,
            presets: accentPresets,
            outlined: true,
            apply: (theme, c) => theme.withBackdrop(theme.backdrop.copyWith(mark: () => c)),
          ),
          const AppGap.s(),
          AppText.caption(l.backdropMarkStrength),
          strength(
            markStrength,
            ChatBackdrop.minMarkStrength,
            (v) => store.set(custom.withBackdrop(b.copyWith(markStrength: v))),
          ),
        ],
        if (b.kind == ChatBackdropKind.gradient) ...[
          const AppGap.m(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (i, (first, second)) in backdropGradients.indexed)
                AppColorDot(
                  square: true,
                  colors: [first ?? t.colors.accent, second ?? ChatBackdrop.defaultSecond],
                  tooltip: _gradientNames(l)[i],
                  selected: b.first == first && b.second == second,
                  onTap: () => store.set(custom.withBackdrop(b.copyWith(first: () => first, second: () => second))),
                ),
              const SizedBox(width: 8),
              AppColorSwatch(
                color: b.first ?? t.colors.accent,
                tooltip: l.gradFirst,
                onTap: () => pickThemeColor(
                  context,
                  ref,
                  l.gradFirst,
                  b.first ?? t.colors.accent,
                  (theme, c) => theme.withBackdrop(theme.backdrop.copyWith(first: () => c)),
                ),
              ),
              AppColorSwatch(
                color: b.second ?? ChatBackdrop.defaultSecond,
                tooltip: l.gradSecond,
                onTap: () => pickThemeColor(
                  context,
                  ref,
                  l.gradSecond,
                  b.second ?? ChatBackdrop.defaultSecond,
                  (theme, c) => theme.withBackdrop(theme.backdrop.copyWith(second: () => c)),
                ),
              ),
            ],
          ),
          const AppGap.s(),
          AppText.caption(l.gradStrength),
          strength(
            b.strength,
            ChatBackdrop.minStrength,
            (v) => store.set(custom.withBackdrop(b.copyWith(strength: v))),
          ),
        ],
      ],
    );
  }
}

/// The colour behind everything in a chat or in a call.
class _BackColor extends StatelessWidget {
  const _BackColor({
    required this.name,
    required this.title,
    required this.value,
    required this.current,
    required this.standard,
  });

  /// In the theme.
  final String name;
  final String title;
  final Color? value;
  final Color current;
  final Color standard;

  @override
  Widget build(BuildContext context) => _ColorChoice(
    title: title,
    value: value,
    current: current,
    standard: [standard],
    standardName: L10n.of(context).backdropLikeTheme,
    presets: ThemeData.estimateBrightnessForColor(standard) == Brightness.dark
        ? backdropDarkPresets
        : backdropLightPresets,
    outlined: true,
    apply: (theme, c) => theme.withColor(name, c),
  );
}

/// Choosing one colour of the theme: as in the theme, ready ones, any.
class _ColorChoice extends ConsumerWidget {
  const _ColorChoice({
    required this.title,
    required this.value,
    required this.current,
    required this.standard,
    required this.standardName,
    required this.presets,
    required this.apply,
    this.outlined = false,
  });

  final String title;

  /// The chosen colour; `null` as in the theme.
  final Color? value;

  /// The colour that is seen now.
  final Color current;
  final List<Color> standard;
  final String standardName;
  final List<Color> presets;
  final CustomTheme Function(CustomTheme theme, Color? color) apply;
  final bool outlined;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void set(Color? c) => ref.read(customThemeProvider.notifier).set(apply(ref.read(customThemeProvider), c));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        AppColorDot(
          colors: standard,
          tooltip: standardName,
          outlined: outlined,
          selected: value == null,
          onTap: () => set(null),
        ),
        for (final c in presets)
          AppColorDot(colors: [c], tooltip: colorHex(c), outlined: outlined, selected: value == c, onTap: () => set(c)),
        AppColorDot(
          colors: [current],
          tooltip: L10n.of(context).accentCustom,
          icon: AppIcons.edit,
          outlined: outlined,
          selected: value != null && !presets.contains(value),
          onTap: () => pickThemeColor(context, ref, title, current, apply),
        ),
      ],
    );
  }
}
