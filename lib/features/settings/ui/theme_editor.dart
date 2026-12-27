import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/custom_theme.dart';
import '../../../ui/theme/themes.dart';
import '../../../ui/theme/tokens.dart';
import 'color_dialog.dart';

/// Editor groups: a part of the app, its title and colours ([AppColors.names]).
/// One colour may be in several groups.
List<(AppThemePart, String, List<String>)> themeColorGroups(L10n l) => [
  (AppThemePart.accent, l.themeGroupAccent, ['accent', 'accentHover', 'onAccent', 'rowActive', 'link']),
  (
    AppThemePart.sidebar,
    l.themeGroupSidebar,
    ['sidebar', 'search', 'rowHover', 'rowActive', 'onAccent', 'textStrong', 'textMuted', 'border'],
  ),
  (AppThemePart.panel, l.themeGroupPanel, ['panel', 'textStrong', 'textMuted']),
  (
    AppThemePart.chat,
    l.themeGroupChat,
    ['chatBackground', 'header', 'text', 'textStrong', 'textMuted', 'scroll', 'border'],
  ),
  (
    AppThemePart.bubbles,
    l.themeGroupBubbles,
    ['bubbleMine', 'bubbleTextMine', 'bubbleMetaMine', 'read', 'bubbleTheirs', 'bubbleMeta', 'bubbleText'],
  ),
  (AppThemePart.composer, l.themeGroupComposer, ['composer', 'text', 'textFaint', 'accent']),
  (AppThemePart.members, l.themeGroupMembers, ['members', 'textStrong', 'textMuted', 'success']),
  (AppThemePart.menu, l.themeGroupMenu, ['menu', 'text', 'accent', 'onAccent', 'border']),
  (
    AppThemePart.window,
    l.themeGroupWindow,
    ['window', 'textStrong', 'text', 'surfaceRaised', 'border', 'titleBar', 'onTitleBar'],
  ),
  (AppThemePart.call, l.themeGroupCall, ['stage', 'stageTile', 'surfaceRaised', 'textStrong', 'success', 'danger']),
  (AppThemePart.status, l.themeGroupStates, ['success', 'danger', 'warning', 'online', 'sleeping']),
  (
    AppThemePart.palette,
    l.themeGroupPalette,
    ['background', 'surface', 'surfaceRaised', 'hover', 'active', 'borderStrong'],
  ),
];

String themeColorLabel(L10n l, String name) => switch (name) {
  'background' => l.themeColorBackground,
  'surface' => l.themeColorSurface,
  'surfaceRaised' => l.themeColorSurfaceRaised,
  'hover' => l.themeColorHover,
  'active' => l.themeColorActive,
  'border' => l.themeColorBorder,
  'borderStrong' => l.themeColorBorderStrong,
  'text' => l.themeColorText,
  'textStrong' => l.themeColorTextStrong,
  'textMuted' => l.themeColorTextMuted,
  'textFaint' => l.themeColorTextFaint,
  'link' => l.themeColorLink,
  'accent' => l.themeColorAccent,
  'accentHover' => l.themeColorAccentHover,
  'onAccent' => l.themeColorOnAccent,
  'success' => l.themeColorSuccess,
  'danger' => l.themeColorDanger,
  'warning' => l.themeColorWarning,
  'bubbleMine' => l.themeColorBubbleMine,
  'bubbleTheirs' => l.themeColorBubbleTheirs,
  'bubbleText' => l.themeColorBubbleText,
  'bubbleMeta' => l.themeColorBubbleMeta,
  'bubbleMetaMine' => l.themeColorBubbleMetaMine,
  'read' => l.themeColorRead,
  'chatBackground' => l.themeColorChatBackground,
  'online' => l.themeColorOnline,
  'sleeping' => l.themeColorSleeping,
  'scroll' => l.themeColorScroll,
  'sidebar' => l.themeElSidebar,
  'search' => l.themeElSearch,
  'panel' => l.themeElPanel,
  'composer' => l.themeElComposer,
  'members' => l.themeElMembers,
  'menu' => l.themeElMenu,
  'window' => l.themeElWindow,
  'rowHover' => l.themeElRowHover,
  'rowActive' => l.themeElRowActive,
  'stage' => l.themeElStage,
  'stageTile' => l.themeElStageTile,
  'header' => l.themeElHeader,
  'titleBar' => l.themeElTitleBar,
  'onTitleBar' => l.themeElOnTitleBar,
  'bubbleTextMine' => l.themeElBubbleTextMine,
  _ => name,
};

/// Whether the theme editor is open (a small window above the app).
class ThemeEditorOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) => state = on;
}

final themeEditorOpenProvider = NotifierProvider<ThemeEditorOpen, bool>(ThemeEditorOpen.new);

/// The "Theme editor" row in settings. Settings hide while editing, so the
/// changes can be seen.
class ThemeEditorCard extends ConsumerWidget {
  const ThemeEditorCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return AppSettingRow(
      title: l.themeEditor,
      description: ref.watch(customThemeProvider).isEmpty ? l.themeEditorDescription : l.themeEditorChanged,
      control: AppButton(
        label: l.themeEditorOpen,
        variant: AppButtonVariant.secondary,
        onPressed: () => ref.read(themeEditorOpenProvider.notifier).set(true),
      ),
    );
  }
}

/// The editor window: it can be moved and collapsed; the app next to it changes
/// at once, and the place coloured by the group gets an outline.
class ThemeEditorWindow extends ConsumerStatefulWidget {
  const ThemeEditorWindow({super.key});

  @override
  ConsumerState<ThemeEditorWindow> createState() => _ThemeEditorWindowState();
}

class _ThemeEditorWindowState extends ConsumerState<ThemeEditorWindow> {
  /// The theme before opening: "Cancel" brings it back.
  late final CustomTheme _before = ref.read(customThemeProvider);
  AppThemePart? _open = AppThemePart.accent;

  /// The colour being chosen now (in the open group).
  String? _color;
  bool _minimized = false;

  CustomThemeStore get _store => ref.read(customThemeProvider.notifier);

  @override
  void initState() {
    super.initState();
    _before;
  }

  @override
  void dispose() {
    AppThemeSpots.clear();
    super.dispose();
  }

  void _close({required bool keep}) {
    if (!keep) _store.set(_before);
    ref.read(themeEditorOpenProvider.notifier).set(false);
  }

  void _toggle(AppThemePart part) {
    setState(() {
      _open = _open == part ? null : part;
      _color = null;
    });
    if (_open == part) AppThemeSpots.flash(part);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final custom = ref.watch(customThemeProvider);
    final base = tokensFor(watchSetting(ref, themeSetting));
    final colors = custom.applyTo(base).colors.toMap();
    final screen = MediaQuery.sizeOf(context);
    final narrow = screen.width < 700;
    final height = _minimized
        ? AppToolWindow.barHeight
        : narrow
        ? screen.height * 0.5
        : (screen.height - 80).clamp(200.0, 640.0);

    final window = AppBack(
      onBack: () => _close(keep: false),
      child: AppToolWindow(
        title: l.themeEditor,
        minimized: _minimized,
        onMinimize: () => setState(() => _minimized = !_minimized),
        onClose: () => _close(keep: false),
        footer: AppButtons(
          end: true,
          children: [
            AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => _close(keep: false)),
            AppButton(label: l.themeEditorDone, variant: AppButtonVariant.primary, onPressed: () => _close(keep: true)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.caption(l.themeEditorHint),
            const AppGap.s(),
            for (final (part, title, names) in themeColorGroups(l))
              AppFold(
                title: title,
                open: _open == part,
                onToggle: () => _toggle(part),
                onHover: () => AppThemeSpots.flash(part),
                children: [
                  if (part == AppThemePart.palette) ...[AppText.caption(l.themeGroupPaletteHint), const AppGap.s()],
                  AppThemePreview(part),
                  for (final name in names) ..._colorRow(l, custom, name, colors[name]!),
                ],
              ),
            AppSettingRow(
              title: l.themeRadius,
              control: SizedBox(
                width: 150,
                child: AppSlider(
                  value: custom.radius ?? base.radii.base,
                  min: CustomTheme.minRadius,
                  max: CustomTheme.maxRadius,
                  divisions: 20,
                  label: '${(custom.radius ?? base.radii.base).round()}',
                  onChanged: (v) => _store.set(custom.withRadius(v)),
                ),
              ),
            ),
            const AppGap.s(),
            AppButtons(
              children: [
                AppButton(
                  label: l.themeCopy,
                  icon: AppIcons.copy,
                  variant: AppButtonVariant.secondary,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: custom.encode(shared: true)));
                    if (context.mounted) showAppToast(context, l.themeCopied);
                  },
                ),
                AppButton(label: l.themePaste, variant: AppButtonVariant.secondary, onPressed: _paste),
                AppButton(
                  label: l.themeResetAll,
                  variant: AppButtonVariant.ghost,
                  onPressed: custom.isEmpty ? null : () => _store.set(const CustomTheme()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (narrow) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(height: height, child: window),
      );
    }
    return AppFloating(
      place: ref.watch(themeEditorPlaceProvider),
      onPlace: ref.read(themeEditorPlaceProvider.notifier).set,
      height: height,
      minWidth: 380,
      child: window,
    );
  }

  /// A colour of the group; pressing the sample unfolds the picker under the
  /// row.
  List<Widget> _colorRow(L10n l, CustomTheme custom, String name, Color color) => [
    AppSettingRow(
      title: themeColorLabel(l, name),
      control: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (custom.colors.containsKey(name))
            AppIconButton(
              icon: AppIcons.undo,
              tooltip: l.themeColorReset,
              onPressed: () => _store.set(custom.withColor(name, null)),
            ),
          AppColorSwatch(color: color, onTap: () => setState(() => _color = _color == name ? null : name)),
        ],
      ),
    ),
    if (_color == name)
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppColorPicker(
          key: ValueKey(name),
          value: color,
          hueLabel: l.colorHue,
          saturationLabel: l.colorSaturation,
          brightnessLabel: l.colorBrightness,
          onChanged: (c) => _store.set(ref.read(customThemeProvider).withColor(name, c)),
        ),
      ),
  ];

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    final theme = text == null ? null : CustomTheme.decode(text, foreign: true);
    if (!mounted) return;
    if (theme == null) {
      showAppToast(context, L10n.of(context).themePasteInvalid, tone: AppStatusTone.warning);
    } else {
      _store.set(theme);
    }
  }
}

/// Choosing a colour: seen at once across the app, "Cancel" brings back what
/// was.
Future<void> pickThemeColor(
  BuildContext context,
  WidgetRef ref,
  String title,
  Color current,
  CustomTheme Function(CustomTheme theme, Color color) apply,
) async {
  final store = ref.read(customThemeProvider.notifier);
  final before = ref.read(customThemeProvider);
  final color = await pickColor(
    context,
    title: title,
    current: current,
    onChanged: (c) => store.set(apply(ref.read(customThemeProvider), c)),
  );
  if (color == null) store.set(before);
}
