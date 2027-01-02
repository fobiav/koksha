// Ready themes and building [ThemeData] from tokens.
//
// [buildThemeData] also sets up standard Flutter elements (scrollbars, text
// selection, tooltips) from the same tokens, so nothing in the app has a colour
// of its own.

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Built-in themes.
enum AppThemeId { dark, gray, night, light }

const _dark = AppColors(
  background: Color(0xFF0E1621),
  surface: Color(0xFF17212B),
  surfaceRaised: Color(0xFF242F3D),
  hover: Color(0xFF202B36),
  active: Color(0xFF2B5278),
  border: Color(0xFF0B1117),
  borderStrong: Color(0xFF2F3B48),
  text: Color(0xFFE9EDF1),
  textStrong: Color(0xFFFFFFFF),
  textMuted: Color(0xFF8296AA),
  textFaint: Color(0xFF64788C),
  accent: Color(0xFF5288C1),
  accentHover: Color(0xFF4A7AB0),
  onAccent: Color(0xFFFFFFFF),
  link: Color(0xFF71B8F5),
  success: Color(0xFF23A55A),
  danger: Color(0xFFF23F43),
  warning: Color(0xFFF0B232),
  bubbleMine: Color(0xFF375A81),
  bubbleTheirs: Color(0xFF182533),
  bubbleText: Color(0xFFFFFFFF),
  bubbleMeta: Color(0xFF7D8E9E),
  bubbleMetaMine: Color(0xFFA9C6E6),
  read: Color(0xFF8AD0FF),
  chatBackground: Color(0xFF0E1621),
  online: Color(0xFF64B5EF),
  sleeping: Color(0xFF8B7CF6),
  scroll: Color(0xFF2F3B48),
  bubbleBase: Color(0xFF0E1621),
  bubbleShare: 0.6,
);

/// The same as [_dark] without its blue: everything is neutral gray.
const _gray = AppColors(
  background: Color(0xFF161616),
  surface: Color(0xFF212121),
  surfaceRaised: Color(0xFF2F2F2F),
  hover: Color(0xFF2A2A2A),
  active: Color(0xFF464646),
  border: Color(0xFF111111),
  borderStrong: Color(0xFF3B3B3B),
  text: Color(0xFFEDEDED),
  textStrong: Color(0xFFFFFFFF),
  textMuted: Color(0xFF9A9A9A),
  textFaint: Color(0xFF7C7C7C),
  accent: Color(0xFF6E6E6E),
  accentHover: Color(0xFF616161),
  onAccent: Color(0xFFFFFFFF),
  link: Color(0xFFCFCFCF),
  success: Color(0xFF23A55A),
  danger: Color(0xFFF23F43),
  warning: Color(0xFFF0B232),
  bubbleMine: Color(0xFF4A4A4A),
  bubbleTheirs: Color(0xFF262626),
  bubbleText: Color(0xFFFFFFFF),
  bubbleMeta: Color(0xFF919191),
  bubbleMetaMine: Color(0xFFC4C4C4),
  read: Color(0xFFFFFFFF),
  chatBackground: Color(0xFF161616),
  online: Color(0xFFC4C4C4),
  sleeping: Color(0xFF8B7CF6),
  scroll: Color(0xFF3B3B3B),
  bubbleBase: Color(0xFF161616),
  bubbleShare: 0.6,
);

const _night = AppColors(
  background: Color(0xFF000000),
  surface: Color(0xFF0B0B0B),
  surfaceRaised: Color(0xFF1C1C1C),
  hover: Color(0xFF161616),
  active: Color(0xFF253D57),
  border: Color(0xFF161616),
  borderStrong: Color(0xFF2C2C2C),
  text: Color(0xFFE9EDF1),
  textStrong: Color(0xFFFFFFFF),
  textMuted: Color(0xFF8A8A8A),
  textFaint: Color(0xFF666666),
  accent: Color(0xFF5288C1),
  accentHover: Color(0xFF4A7AB0),
  onAccent: Color(0xFFFFFFFF),
  link: Color(0xFF71B8F5),
  success: Color(0xFF23A55A),
  danger: Color(0xFFF23F43),
  warning: Color(0xFFF0B232),
  bubbleMine: Color(0xFF253D57),
  bubbleTheirs: Color(0xFF161616),
  bubbleText: Color(0xFFFFFFFF),
  bubbleMeta: Color(0xFF8A8A8A),
  bubbleMetaMine: Color(0xFFB9CDE3),
  read: Color(0xFF8AD0FF),
  chatBackground: Color(0xFF000000),
  online: Color(0xFF64B5EF),
  sleeping: Color(0xFF8B7CF6),
  scroll: Color(0xFF2C2C2C),
  bubbleBase: Color(0xFF000000),
  bubbleShare: 0.45,
);

const _light = AppColors(
  background: Color(0xFFF5F6F8),
  surface: Color(0xFFFFFFFF),
  surfaceRaised: Color(0xFFE6E9ED),
  hover: Color(0xFFEDEFF2),
  active: Color(0xFFDCEBFC),
  border: Color(0xFFE4E6E9),
  borderStrong: Color(0xFFCFD4D9),
  text: Color(0xFF121416),
  textStrong: Color(0xFF000000),
  textMuted: Color(0xFF5F6B76),
  textFaint: Color(0xFF8A949D),
  accent: Color(0xFF3390EC),
  accentHover: Color(0xFF2B7FD4),
  onAccent: Color(0xFFFFFFFF),
  link: Color(0xFF1A73C8),
  success: Color(0xFF1E8E4E),
  danger: Color(0xFFD93034),
  warning: Color(0xFFC98A0E),
  bubbleMine: Color(0xFFD6E9FB),
  bubbleTheirs: Color(0xFFFFFFFF),
  bubbleText: Color(0xFF000000),
  bubbleMeta: Color(0xFF7F8B95),
  bubbleMetaMine: Color(0xFF2B79A9),
  read: Color(0xFF3390EC),
  chatBackground: Color(0xFFDFE7EC),
  online: Color(0xFF1F7FD6),
  sleeping: Color(0xFF8B7CF6),
  scroll: Color(0xFFC3C8CE),
  bubbleBase: Color(0xFFFFFFFF),
  bubbleShare: 0.2,
  // Raised by its shadow: the gray of the buttons would look switched off.
  elements: {'menu': Color(0xFFFFFFFF)},
);

/// Tokens of a built-in theme.
AppTokens tokensFor(AppThemeId id) => switch (id) {
  AppThemeId.dark => const AppTokens(colors: _dark),
  AppThemeId.gray => const AppTokens(colors: _gray),
  AppThemeId.night => const AppTokens(colors: _night),
  AppThemeId.light => const AppTokens(colors: _light, brightness: Brightness.light),
};

/// [ThemeData] for MaterialApp from tokens.
ThemeData buildThemeData(AppTokens t) {
  final c = t.colors;
  final scheme = ColorScheme.fromSeed(seedColor: c.accent, brightness: t.brightness).copyWith(
    primary: c.accent,
    onPrimary: c.onAccent,
    surface: c.surface,
    onSurface: c.text,
    error: c.danger,
    outline: c.borderStrong,
    outlineVariant: c.border,
    onSurfaceVariant: c.textMuted,
    secondary: c.accent,
    onSecondary: c.onAccent,
    primaryContainer: c.active,
    onPrimaryContainer: c.textStrong,
    secondaryContainer: c.active,
    onSecondaryContainer: c.textStrong,
    surfaceContainerLowest: c.background,
    surfaceContainerLow: c.window,
    surfaceContainer: c.window,
    surfaceContainerHigh: c.window,
    surfaceContainerHighest: c.surfaceRaised,
    surfaceTint: const Color(0x00000000),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: t.font,
    fontFamilyFallback: const [emojiFont],
    brightness: t.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
    canvasColor: c.surface,
    dividerColor: c.border,
    textTheme: TextTheme(bodyMedium: t.text.body, bodyLarge: t.text.body, titleLarge: t.text.title),
    textSelectionTheme: TextSelectionThemeData(cursorColor: c.accent, selectionColor: c.accent.withValues(alpha: 0.35)),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(c.scroll),
      thickness: const WidgetStatePropertyAll(8),
      radius: Radius.circular(t.radii.tail),
    ),
    tooltipTheme: TooltipThemeData(
      constraints: BoxConstraints(minHeight: t.sizes.small),
      padding: EdgeInsets.symmetric(horizontal: t.space.s, vertical: t.space.xs),
      // Dark in every theme: seen over anything.
      decoration: BoxDecoration(color: const Color(0xF2050709), borderRadius: BorderRadius.circular(t.radii.s)),
      textStyle: t.text.caption.copyWith(color: const Color(0xFFFFFFFF)),
    ),
    extensions: [t],
  );
}
