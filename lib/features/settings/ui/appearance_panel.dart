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
    final accent = custom.colors['accent'];
    final base = tokensFor(watchSetting(ref, themeSetting));
    final textSize = custom.textScale * CustomTheme.baseTextSize;

    Widget title(String text) =>
        Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: AppText.section(text));
    Widget range(double value, double min, double max, String label, ValueChanged<double> onChanged) => Row(
      children: [
        Expanded(
          child: AppSlider(value: value, min: min, max: max, divisions: (max - min).round(), onChanged: onChanged),
        ),
        SizedBox(width: 56, child: AppText.muted(label, align: TextAlign.end)),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsList(SettingsSection.appearance),
        AppText.section(l.accentTitle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppColorDot(
              colors: [base.colors.accent, accentPresets[1]],
              tooltip: l.accentDefault,
              selected: accent == null,
              onTap: () => store.set(custom.withColor('accent', null)),
            ),
            for (final c in accentPresets)
              AppColorDot(
                colors: [c],
                tooltip: colorHex(c),
                selected: accent == c.toARGB32(),
                onTap: () => store.set(custom.withColor('accent', c)),
              ),
            AppColorDot(
              colors: [t.colors.accent],
              tooltip: l.accentCustom,
              icon: AppIcons.edit,
              selected: accent != null && !accentPresets.any((c) => c.toARGB32() == accent),
              onTap: () => pickThemeColor(
                context,
                ref,
                l.accentTitle,
                t.colors.accent,
                (theme, c) => theme.withColor('accent', c),
              ),
            ),
          ],
        ),
        title(l.backdropTitle),
        _Backdrops(custom: custom),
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
    final b = now.backdrop;
    ref
        .read(customThemeProvider.notifier)
        .set(
          now.withBackdrop(
            ChatBackdrop(kind: kind, first: b.first, second: b.second, strength: b.strength, image: image ?? b.image),
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final b = custom.backdrop;
    final store = ref.read(customThemeProvider.notifier);
    ChatBackdrop gradient({Color? first, Color? second, double? strength}) => ChatBackdrop(
      first: first ?? b.first,
      second: second ?? b.second,
      strength: strength ?? b.strength,
      image: b.image,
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
                      : AppBackdropPreview(
                          backdrop: ChatBackdrop(
                            kind: kind,
                            first: b.first,
                            second: b.second,
                            strength: b.strength,
                            image: b.image,
                          ),
                        ),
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
                  onTap: () => store.set(
                    custom.withBackdrop(
                      ChatBackdrop(first: first, second: second, strength: b.strength, image: b.image),
                    ),
                  ),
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
                  (theme, c) => theme.withBackdrop(gradient(first: c)),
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
                  (theme, c) => theme.withBackdrop(gradient(second: c)),
                ),
              ),
            ],
          ),
          const AppGap.s(),
          AppText.caption(l.gradStrength),
          Row(
            children: [
              Expanded(
                child: AppSlider(
                  value: b.strength,
                  min: ChatBackdrop.minStrength,
                  max: ChatBackdrop.maxStrength,
                  onChanged: (v) => store.set(custom.withBackdrop(gradient(strength: v))),
                ),
              ),
              SizedBox(width: 56, child: AppText.muted(l.percent((b.strength * 100).round()), align: TextAlign.end)),
            ],
          ),
        ],
      ],
    );
  }
}
