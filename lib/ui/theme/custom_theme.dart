// Custom appearance: edits on top of a built-in theme (colours by
// [AppColors.names], corner radius, text size, font, chat background). Stored
// on the device (`customThemeProvider`), passed between devices and people as
// JSON.

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Fonts to choose from (families from `pubspec.yaml`).
const appFonts = [
  'Inter',
  'Rubik',
  'Nunito',
  'Montserrat',
  'Manrope',
  'Comfortaa',
  'PT Sans',
  'Roboto',
  'Philosopher',
  'Caveat',
  'Pacifico',
];

/// Accents to choose from.
const accentPresets = [
  Color(0xFF3390EC),
  Color(0xFF5865F2),
  Color(0xFF8E5EF2),
  Color(0xFFEB459E),
  Color(0xFFED4245),
  Color(0xFFF47B2A),
  Color(0xFFF0B232),
  Color(0xFF3BA55C),
  Color(0xFF1ABC9C),
];

/// Ready gradients of the chat background; `null` is "like the accent".
const backdropGradients = <(Color?, Color?)>[
  (null, null),
  (Color(0xFF3B6FD8), Color(0xFFC43BB0)),
  (Color(0xFF16A085), Color(0xFF2C6FBB)),
  (Color(0xFFE67E22), Color(0xFFC0392B)),
  (Color(0xFF8E5EF2), Color(0xFFEB459E)),
  (Color(0xFF2ECC71), Color(0xFFF1C40F)),
  (Color(0xFF7F8C8D), Color(0xFF34495E)),
  (Color(0xFFFF6B9A), Color(0xFFFFD166)),
];

@immutable
class CustomTheme {
  const CustomTheme({
    this.colors = const {},
    this.radius,
    this.bubbleRadius,
    this.textScale = 1,
    this.font,
    this.backdrop = const ChatBackdrop(),
    this.compact = false,
  });

  /// Replaced colours: name → ARGB.
  final Map<String, int> colors;

  /// Base corner radius; `null` as in the built-in theme.
  final double? radius;

  /// Message corner radius; `null` derives it from the base one.
  final double? bubbleRadius;
  final double textScale;

  /// A font from [appFonts]; `null` for the system one.
  final String? font;
  final ChatBackdrop backdrop;
  final bool compact;

  static const minRadius = 0.0;
  static const maxRadius = 20.0;
  static const minBubbleRadius = 4.0;
  static const maxBubbleRadius = 22.0;

  /// Size of ordinary text at scale 1.
  static const baseTextSize = 15.0;
  static const minTextSize = 13.0;
  static const maxTextSize = 19.0;

  bool get isEmpty =>
      colors.isEmpty &&
      radius == null &&
      bubbleRadius == null &&
      textScale == 1 &&
      font == null &&
      backdrop == const ChatBackdrop() &&
      !compact;

  AppTokens applyTo(AppTokens base) => base.copyWith(
    colors: base.colors.withOverrides({for (final e in colors.entries) e.key: Color(e.value)}),
    radii: AppRadii(base: radius ?? base.radii.base, bubbleBase: bubbleRadius),
    textScale: textScale,
    font: font,
    backdrop: backdrop,
    compact: compact,
  );

  /// Over the look the person has chosen: only what is set here changes. A look
  /// that cannot be read is not applied, otherwise nobody would find the way to
  /// turn it off.
  AppTokens applyAsLook(AppTokens on) {
    final next = on.copyWith(
      colors: on.colors.withOverrides({
        for (final e in colors.entries) e.key: Color(_grounds.contains(e.key) ? e.value | 0xFF000000 : e.value),
      }),
      radii: AppRadii(base: radius ?? on.radii.base, bubbleBase: bubbleRadius ?? on.radii.bubbleBase),
      textScale: textScale == 1 ? on.textScale : textScale,
      font: font ?? on.font,
      backdrop: backdrop == const ChatBackdrop() ? on.backdrop : backdrop,
      compact: compact || on.compact,
    );
    final c = next.colors;
    final readable = [
      (c.text, c.background),
      (c.text, c.surface),
      (c.text, c.window),
      (c.text, c.menu),
      (c.textStrong, c.window),
      (c.textStrong, c.surface),
      (c.bubbleText, c.bubbleMine),
      (c.bubbleText, c.bubbleTheirs),
      (c.onAccent, c.accent),
    ].every((p) => _contrast(p.$1, p.$2) >= 2);
    return readable ? next : on;
  }

  static const _grounds = {
    'background', 'surface', 'surfaceRaised', 'sidebar', 'panel', 'composer', 'members', 'menu', 'window', 'accent', //
  };

  static double _contrast(Color a, Color b) {
    final (x, y) = (Color.alphaBlend(a, b).computeLuminance(), b.computeLuminance());
    return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
  }

  CustomTheme _copy({
    Map<String, int>? colors,
    double? Function()? radius,
    double? bubbleRadius,
    double? textScale,
    String? Function()? font,
    ChatBackdrop? backdrop,
    bool? compact,
  }) => CustomTheme(
    colors: colors ?? this.colors,
    radius: radius == null ? this.radius : radius(),
    bubbleRadius: bubbleRadius ?? this.bubbleRadius,
    textScale: textScale ?? this.textScale,
    font: font == null ? this.font : font(),
    backdrop: backdrop ?? this.backdrop,
    compact: compact ?? this.compact,
  );

  CustomTheme withColor(String name, Color? color) {
    final next = {...colors};
    color == null ? next.remove(name) : next[name] = color.toARGB32();
    return _copy(colors: next);
  }

  CustomTheme withRadius(double? r) => _copy(radius: () => r);
  CustomTheme withBubbleRadius(double r) => _copy(bubbleRadius: r);
  CustomTheme withTextScale(double s) => _copy(textScale: s);
  CustomTheme withFont(String? f) => _copy(font: () => f);
  CustomTheme withBackdrop(ChatBackdrop b) => _copy(backdrop: b);
  CustomTheme withCompact(bool on) => _copy(compact: on);

  static String _hex(int argb) => '#${argb.toRadixString(16).padLeft(8, '0')}';

  static int? _parseHex(Object? v) {
    if (v is! String) return null;
    final hex = v.startsWith('#') ? v.substring(1) : v;
    if (hex.length > 8) return null;
    return int.tryParse(hex.length == 6 ? 'ff$hex' : hex, radix: 16);
  }

  /// `shared` is for the clipboard: without the picture, which exists only
  /// here.
  Map<String, Object?> toJson({bool shared = false}) => {
    'colors': {for (final e in colors.entries) e.key: _hex(e.value)},
    'radius': ?radius,
    'bubble_radius': ?bubbleRadius,
    if (textScale != 1) 'text_scale': textScale,
    'font': ?font,
    if (backdrop != const ChatBackdrop())
      'backdrop': {
        'kind': shared && backdrop.kind == ChatBackdropKind.image ? ChatBackdropKind.plain.name : backdrop.kind.name,
        if (backdrop.first case final c?) 'first': _hex(c.toARGB32()),
        if (backdrop.second case final c?) 'second': _hex(c.toARGB32()),
        'strength': backdrop.strength,
        if (!shared) 'image': ?backdrop.image,
      },
    if (compact) 'compact': true,
  };

  String encode({bool shared = false}) => jsonEncode(toJson(shared: shared));

  static ChatBackdrop _backdrop(Object? j, {required bool foreign}) {
    if (j is! Map<String, dynamic>) return const ChatBackdrop();
    final first = _parseHex(j['first']);
    final second = _parseHex(j['second']);
    final strength = j['strength'];
    final image = foreign ? null : j['image'];
    final kind = ChatBackdropKind.values.asNameMap()[j['kind']] ?? ChatBackdropKind.gradient;
    return ChatBackdrop(
      kind: foreign && kind == ChatBackdropKind.image ? ChatBackdropKind.plain : kind,
      first: first == null ? null : Color(first),
      second: second == null ? null : Color(second),
      strength: strength is num
          ? strength.toDouble().clamp(ChatBackdrop.minStrength, ChatBackdrop.maxStrength)
          : ChatBackdrop.defaultStrength,
      image: image is String ? image : null,
    );
  }

  /// Parse theme JSON; unknown and damaged fields are skipped. `null` if it is
  /// not a theme. A [foreign] one (pasted, from an extension) brings no path to
  /// a picture: opening a path on another computer tells it who has opened.
  static CustomTheme? decode(String raw, {bool foreign = false}) {
    try {
      final j = jsonDecode(raw);
      if (j is! Map<String, dynamic>) return null;
      final colors = <String, int>{};
      if (j['colors'] case final Map<String, dynamic> m) {
        for (final e in m.entries) {
          final n = _parseHex(e.value);
          if (n != null && AppColors.names.contains(e.key)) colors[e.key] = n;
        }
      }
      final r = j['radius'];
      final b = j['bubble_radius'];
      final s = j['text_scale'];
      final font = j['font'];
      return CustomTheme(
        colors: colors,
        radius: r is num ? r.toDouble().clamp(minRadius, maxRadius) : null,
        bubbleRadius: b is num ? b.toDouble().clamp(minBubbleRadius, maxBubbleRadius) : null,
        textScale: s is num ? s.toDouble().clamp(minTextSize / baseTextSize, maxTextSize / baseTextSize) : 1,
        font: appFonts.contains(font) ? font as String : null,
        backdrop: _backdrop(j['backdrop'], foreign: foreign),
        compact: j['compact'] == true,
      );
    } catch (_) {
      return null;
    }
  }
}
