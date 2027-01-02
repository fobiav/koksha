// Design tokens: the only place where colours, sizes, corner radii and fonts
// are defined. The rest of the app takes values from here (through
// `context.tokens`) instead of writing numbers and colours itself.
//
// A new colour is a field in [AppColors] + a value in every theme in
// `themes.dart`.

import 'package:material_ui/material_ui.dart';

import 'decor.dart';

export 'decor.dart';

/// Emoji look the same on every system, and none of them is an empty box.
const emojiFont = 'Noto Color Emoji';

/// Theme colours.
@immutable
class AppColors {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.hover,
    required this.active,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textStrong,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.accentHover,
    required this.onAccent,
    required this.link,
    required this.success,
    required this.danger,
    required this.warning,
    required this.bubbleMine,
    required this.bubbleTheirs,
    required this.bubbleText,
    required this.bubbleMeta,
    required this.bubbleMetaMine,
    required this.read,
    required this.chatBackground,
    required this.online,
    required this.sleeping,
    required this.scroll,
    required this.bubbleBase,
    required this.bubbleShare,
    this.elements = const {},
  });

  /// Window background.
  final Color background;

  /// Panels (chat list, cards).
  final Color surface;

  /// Raised elements (input fields, menus, secondary buttons).
  final Color surfaceRaised;

  /// Hover over a row or button.
  final Color hover;

  /// Selected row.
  final Color active;
  final Color border;
  final Color borderStrong;

  /// Ordinary text.
  final Color text;

  /// Headings and important text.
  final Color textStrong;

  /// Captions and secondary text.
  final Color textMuted;

  /// Very pale text (hints in fields).
  final Color textFaint;

  /// Accent: primary buttons, links, selection.
  final Color accent;
  final Color accentHover;

  /// Text and icons over the accent.
  final Color onAccent;
  final Color link;
  final Color success;
  final Color danger;
  final Color warning;

  /// My message bubble. If not set in the editor, it is mixed from the accent.
  final Color bubbleMine;

  /// Someone else's message bubble.
  final Color bubbleTheirs;

  /// Text in a bubble.
  final Color bubbleText;

  /// Time in someone else's bubble.
  final Color bubbleMeta;

  /// Time in the own bubble.
  final Color bubbleMetaMine;

  /// "Read" ticks.
  final Color read;

  /// Chat background.
  final Color chatBackground;

  /// The "online" caption.
  final Color online;

  /// The "sleeping" dot.
  final Color sleeping;

  /// Scrollbar.
  final Color scroll;

  /// What [bubbleMine] is mixed from: a [bubbleShare] fraction of the accent
  /// over [bubbleBase]; changing the accent changes own bubbles too.
  final Color bubbleBase;
  final double bubbleShare;

  /// Own colours of separate places; if not set, the "parent" colour from
  /// [parents] is used.
  final Map<String, Color> elements;

  /// Separate places and whose colour they take while they have none of their
  /// own; [stage] is made from that of a chat.
  static const parents = {
    'sidebar': 'surface',
    'search': 'surfaceRaised',
    'panel': 'sidebar',
    'composer': 'surface',
    'members': 'surface',
    'menu': 'surfaceRaised',
    'window': 'background',
    'rowHover': 'hover',
    'rowActive': 'active',
    'stageTile': 'surface',
    'header': 'surface',
    'titleBar': 'surface',
    'onTitleBar': 'text',
    'bubbleTextMine': 'bubbleText',
  };

  /// All separate places.
  static final places = [...parents.keys, 'stage'];

  Color _element(String name, Color parent) => elements[name] ?? parent;

  /// Chat list on the left.
  Color get sidebar => _element('sidebar', surface);

  /// Its search field.
  Color get search => _element('search', surfaceRaised);

  /// Bottom panel: profile and call.
  Color get panel => _element('panel', sidebar);

  /// Message field.
  Color get composer => _element('composer', surface);

  /// An icon in the accent colour that has to catch the eye ("Send"): a pale or a gray accent is
  /// moved away from the message field until it stands out, in one's own theme too.
  Color get accentStrong {
    if (HSLColor.fromColor(accent).saturation < 0.12) return textStrong;
    final back = composer;
    final to = back.computeLuminance() < 0.4 ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    for (var part = 0.0; part < 1; part += 0.05) {
      final color = Color.lerp(accent, to, part)!;
      if (contrastOf(color, back) >= 6) return color;
    }
    return textStrong;
  }

  /// A sign on [accentStrong].
  Color get onAccentStrong => [
    onAccent,
    const Color(0xFFFFFFFF),
    const Color(0xFF101214),
  ].reduce((a, b) => contrastOf(b, accentStrong) > contrastOf(a, accentStrong) ? b : a);

  /// Members on the right.
  Color get members => _element('members', surface);

  /// Menu.
  Color get menu => _element('menu', surfaceRaised);

  /// Windows and settings.
  Color get window => _element('window', background);

  /// The chat under the cursor and the selected one.
  Color get rowHover => _element('rowHover', hover);
  Color get rowActive => _element('rowActive', active);

  /// Text on the selected one.
  Color get onRowActive =>
      [textStrong, onAccent].reduce((a, b) => contrastOf(b, rowActiveSeen) > contrastOf(a, rowActiveSeen) ? b : a);

  /// The chosen line as it is seen: a look may make it and the list transparent.
  Color get rowActiveSeen => Color.alphaBlend(rowActive, Color.alphaBlend(sidebar, surface));

  /// The area of a call and a tile of a person without a picture.
  Color get stage => _element('stage', stageOf(chatBackground));

  /// The area of a call beside a chat: darker, and lighter only where there is nothing darker.
  static Color stageOf(Color chat) => chat.computeLuminance() < 0.001
      ? Color.lerp(chat, const Color(0xFFFFFFFF), 0.07)!
      : Color.lerp(chat, const Color(0xFF000000), chat.computeLuminance() < 0.4 ? 0.5 : 0.1)!;
  Color get stageTile => _element('stageTile', surface);

  /// Something done that is being checked.
  Color get checking => background.computeLuminance() < 0.4 ? const Color(0xFFB48CF2) : const Color(0xFF7A4FC9);

  /// The header over a chat.
  Color get header => _element('header', surface);

  /// The own title bar of the window and what is written on it.
  Color get titleBar => _element('titleBar', surface);
  Color get onTitleBar => _element('onTitleBar', text);

  /// Text in own messages.
  Color get bubbleTextMine => _element('bubbleTextMine', bubbleText);

  /// The colours for what is inside an own message, when its text has a colour
  /// of its own: links, buttons and lines are made from it too.
  AppColors? get insideMine {
    final fg = elements['bubbleTextMine'];
    if (fg == null) return null;
    final raised = Color.alphaBlend(fg.withValues(alpha: 0.14), bubbleMine);
    return withOverrides({
      'text': fg,
      'textStrong': fg,
      'bubbleText': fg,
      'textMuted': bubbleMetaMine,
      'textFaint': bubbleMetaMine,
      'link': fg,
      'accent': fg,
      'accentHover': fg.withValues(alpha: 0.85),
      'onAccent': bubbleMine,
      'surface': raised,
      'surfaceRaised': raised,
      'hover': fg.withValues(alpha: 0.12),
      'border': fg.withValues(alpha: 0.3),
      'borderStrong': fg.withValues(alpha: 0.5),
    });
  }

  /// Colour names (for the theme editor and saving it).
  static const names = [
    'background',
    'surface',
    'surfaceRaised',
    'hover',
    'active',
    'border',
    'borderStrong',
    'text',
    'textStrong',
    'textMuted',
    'textFaint',
    'accent',
    'accentHover',
    'onAccent',
    'link',
    'success',
    'danger',
    'warning',
    'bubbleMine',
    'bubbleTheirs',
    'bubbleText',
    'bubbleMeta',
    'bubbleMetaMine',
    'read',
    'chatBackground',
    'online',
    'sleeping',
    'scroll',
    'sidebar',
    'search',
    'panel',
    'composer',
    'members',
    'menu',
    'window',
    'rowHover',
    'rowActive',
    'stage',
    'stageTile',
    'header',
    'titleBar',
    'onTitleBar',
    'bubbleTextMine',
  ];

  /// Colours by the names from [names].
  Map<String, Color> toMap() => {
    'background': background,
    'surface': surface,
    'surfaceRaised': surfaceRaised,
    'hover': hover,
    'active': active,
    'border': border,
    'borderStrong': borderStrong,
    'text': text,
    'textStrong': textStrong,
    'textMuted': textMuted,
    'textFaint': textFaint,
    'accent': accent,
    'accentHover': accentHover,
    'onAccent': onAccent,
    'link': link,
    'success': success,
    'danger': danger,
    'warning': warning,
    'bubbleMine': bubbleMine,
    'bubbleTheirs': bubbleTheirs,
    'bubbleText': bubbleText,
    'bubbleMeta': bubbleMeta,
    'bubbleMetaMine': bubbleMetaMine,
    'read': read,
    'chatBackground': chatBackground,
    'online': online,
    'sleeping': sleeping,
    'scroll': scroll,
    'sidebar': sidebar,
    'search': search,
    'panel': panel,
    'composer': composer,
    'members': members,
    'menu': menu,
    'window': window,
    'rowHover': rowHover,
    'rowActive': rowActive,
    'stage': stage,
    'stageTile': stageTile,
    'header': header,
    'titleBar': titleBar,
    'onTitleBar': onTitleBar,
    'bubbleTextMine': bubbleTextMine,
  };

  /// The same colours with some replaced; unknown names are skipped.
  AppColors withOverrides(Map<String, Color> o) => AppColors(
    background: o['background'] ?? background,
    surface: o['surface'] ?? surface,
    surfaceRaised: o['surfaceRaised'] ?? surfaceRaised,
    hover: o['hover'] ?? hover,
    // What is selected follows one's own accent.
    active:
        o['active'] ??
        (o['accent'] == null ? active : Color.lerp(o['surface'] ?? surface, o['accent'], bubbleShare * 0.75)!),
    border: o['border'] ?? border,
    borderStrong: o['borderStrong'] ?? borderStrong,
    text: o['text'] ?? text,
    textStrong: o['textStrong'] ?? textStrong,
    textMuted: o['textMuted'] ?? textMuted,
    textFaint: o['textFaint'] ?? textFaint,
    accent: o['accent'] ?? accent,
    accentHover:
        o['accentHover'] ??
        (o['accent'] == null ? accentHover : Color.lerp(o['accent'], const Color(0xFF000000), 0.12)!),
    onAccent: o['onAccent'] ?? onAccent,
    link: o['link'] ?? link,
    success: o['success'] ?? success,
    danger: o['danger'] ?? danger,
    warning: o['warning'] ?? warning,
    bubbleMine:
        o['bubbleMine'] ?? (o['accent'] == null ? bubbleMine : Color.lerp(bubbleBase, o['accent'], bubbleShare)!),
    bubbleTheirs: o['bubbleTheirs'] ?? bubbleTheirs,
    bubbleText: o['bubbleText'] ?? bubbleText,
    bubbleMeta: o['bubbleMeta'] ?? bubbleMeta,
    bubbleMetaMine: o['bubbleMetaMine'] ?? bubbleMetaMine,
    read: o['read'] ?? read,
    chatBackground: o['chatBackground'] ?? chatBackground,
    online: o['online'] ?? online,
    sleeping: o['sleeping'] ?? sleeping,
    scroll: o['scroll'] ?? scroll,
    bubbleBase: bubbleBase,
    bubbleShare: bubbleShare,
    elements: {...elements, for (final name in places) name: ?o[name]},
  );

  static Map<String, Color> _lerpElements(AppColors a, AppColors b, double t) {
    if (a.elements.isEmpty && b.elements.isEmpty) return const {};
    if (t >= 1) return b.elements;
    final from = a.toMap(), to = b.toMap();
    return {for (final name in places) name: Color.lerp(from[name], to[name], t)!};
  }

  static AppColors lerp(AppColors a, AppColors b, double t) {
    Color l(Color x, Color y) => Color.lerp(x, y, t)!;
    return AppColors(
      background: l(a.background, b.background),
      surface: l(a.surface, b.surface),
      surfaceRaised: l(a.surfaceRaised, b.surfaceRaised),
      hover: l(a.hover, b.hover),
      active: l(a.active, b.active),
      border: l(a.border, b.border),
      borderStrong: l(a.borderStrong, b.borderStrong),
      text: l(a.text, b.text),
      textStrong: l(a.textStrong, b.textStrong),
      textMuted: l(a.textMuted, b.textMuted),
      textFaint: l(a.textFaint, b.textFaint),
      accent: l(a.accent, b.accent),
      accentHover: l(a.accentHover, b.accentHover),
      onAccent: l(a.onAccent, b.onAccent),
      link: l(a.link, b.link),
      success: l(a.success, b.success),
      danger: l(a.danger, b.danger),
      warning: l(a.warning, b.warning),
      bubbleMine: l(a.bubbleMine, b.bubbleMine),
      bubbleTheirs: l(a.bubbleTheirs, b.bubbleTheirs),
      bubbleText: l(a.bubbleText, b.bubbleText),
      bubbleMeta: l(a.bubbleMeta, b.bubbleMeta),
      bubbleMetaMine: l(a.bubbleMetaMine, b.bubbleMetaMine),
      read: l(a.read, b.read),
      chatBackground: l(a.chatBackground, b.chatBackground),
      online: l(a.online, b.online),
      sleeping: l(a.sleeping, b.sleeping),
      scroll: l(a.scroll, b.scroll),
      bubbleBase: l(a.bubbleBase, b.bubbleBase),
      bubbleShare: a.bubbleShare + (b.bubbleShare - a.bubbleShare) * t,
      elements: _lerpElements(a, b, t),
    );
  }
}

/// Gaps. Used through `context.tokens.space`.
@immutable
class AppSpacing {
  const AppSpacing();

  /// Between messages of one author.
  double get xxs => 2;

  /// Between neighbours, from what lights up to the edge around it.
  double get xs => 4;

  /// Between an icon and its text, from a list to the edges of its panel.
  double get s => 8;

  /// Inside of rows and cards, between cards.
  double get m => 12;

  /// Sides of a window and of a button.
  double get l => 16;

  /// Edges of a page.
  double get xl => 24;

  /// Around what stands alone on an empty screen.
  double get xxl => 32;
}

/// Heights of what is pressed and typed in, and sizes of icons. There are no others.
@immutable
class AppSizes {
  const AppSizes({this.touch = false});

  /// A finger needs at least [_finger].
  final bool touch;

  static const _finger = 44.0;

  double _tap(double mouse) => touch && mouse < _finger ? _finger : mouse;

  /// A button beside a text, inside a field.
  double get small => touch ? 36 : 28;

  /// A button, a field, a row of a menu or of settings.
  double get row => _tap(36);

  /// A button in the message field.
  double get tool => _tap(40);

  /// The message field, a button of a call.
  double get large => touch ? 52 : 48;

  /// The header of a panel.
  double get header => 56;

  /// A row of the chat list.
  double get chat => touch ? 72 : 64;

  /// Beside a text.
  double get iconS => touch ? 20 : 16;

  /// In a button.
  double get iconM => touch ? 24 : 20;

  /// In a call and in large buttons.
  double get iconL => 24;

  /// Alone on an empty screen, over a picture.
  double get iconXl => 48;
}

/// Corner radii.
@immutable
class AppRadii {
  const AppRadii({this.base = 8, this.bubbleBase});

  /// Base corner radius; the others are computed from it, so one setting in the
  /// theme editor changes everything consistently.
  final double base;

  /// Check boxes, hints, labels on pictures.
  double get s => base * 0.75;

  /// What is pressed: buttons, fields, rows.
  double get m => base;

  /// What holds other things: cards, menus, windows.
  double get l => base * 1.5;

  /// The corner of a bubble at its tail and between bubbles of one author.
  double get tail => base / 2;

  /// The corner of what lies inside another corner with a [gap] between them.
  double inside(double outer, double gap) => outer > gap ? outer - gap : 0;

  /// Message bubbles.
  double get bubble => bubbleBase ?? base * 2;

  /// Own bubble radius; `null` computes it from the base one.
  final double? bubbleBase;
  double get pill => 999;
}

/// Pattern of the chat background.
enum ChatBackdropKind { gradient, plain, dots, waves, image }

/// Chat background over `chatBackground`.
@immutable
class ChatBackdrop {
  const ChatBackdrop({
    this.kind = ChatBackdropKind.gradient,
    this.first,
    this.second,
    this.strength = defaultStrength,
    this.mark,
    this.markStrength,
    this.image,
  });

  final ChatBackdropKind kind;

  /// Colours of the gradient spots; `null` for the accent and [defaultSecond].
  final Color? first;
  final Color? second;

  /// Gradient strength.
  final double strength;

  /// Colour of the dots or stripes; `null` for the text and the accent.
  final Color? mark;

  /// How visible the dots or stripes are; `null` for [defaultMarkStrength].
  final double? markStrength;

  /// Picture file on this device.
  final String? image;

  static const defaultSecond = Color(0xFFC43BB0);
  static const defaultStrength = 0.22;
  static const minStrength = 0.05;
  static const maxStrength = 0.6;
  static const minMarkStrength = 0.02;

  static double defaultMarkStrength(ChatBackdropKind kind) => kind == ChatBackdropKind.dots ? 0.1 : 0.07;

  /// Fields that may become `null` are given as functions.
  ChatBackdrop copyWith({
    ChatBackdropKind? kind,
    Color? Function()? first,
    Color? Function()? second,
    double? strength,
    Color? Function()? mark,
    double? markStrength,
    String? image,
  }) => ChatBackdrop(
    kind: kind ?? this.kind,
    first: first == null ? this.first : first(),
    second: second == null ? this.second : second(),
    strength: strength ?? this.strength,
    mark: mark == null ? this.mark : mark(),
    markStrength: markStrength ?? this.markStrength,
    image: image ?? this.image,
  );

  @override
  bool operator ==(Object other) =>
      other is ChatBackdrop &&
      other.kind == kind &&
      other.first == first &&
      other.second == second &&
      other.strength == strength &&
      other.mark == mark &&
      other.markStrength == markStrength &&
      other.image == image;

  @override
  int get hashCode => Object.hash(kind, first, second, strength, mark, markStrength, image);
}

/// Typography. Styles are built from theme colours.
@immutable
class AppTypography {
  const AppTypography(this._c, {this.scale = 1, this.titleFont});

  final AppColors _c;

  /// Text scale (from the theme editor).
  final double scale;

  /// A font of titles ([AppDecor.titleFont]).
  final String? titleFont;

  /// Fonts for titles have one weight: a made-up bold one looks dirty.
  TextStyle _title(TextStyle s) => titleFont == null
      ? s
      : s.copyWith(fontFamily: titleFont, fontWeight: appTitleFonts.contains(titleFont) ? FontWeight.w400 : null);

  TextStyle get display => _title(
    TextStyle(fontSize: 24 * scale, letterSpacing: 0, fontWeight: FontWeight.w700, color: _c.textStrong, height: 1.25),
  );
  TextStyle get title => _title(
    TextStyle(fontSize: 20 * scale, letterSpacing: 0, fontWeight: FontWeight.w600, color: _c.textStrong, height: 1.25),
  );
  TextStyle get heading => _title(
    TextStyle(fontSize: 16 * scale, letterSpacing: 0, fontWeight: FontWeight.w600, color: _c.textStrong, height: 1.3),
  );
  TextStyle get body => TextStyle(fontSize: 15 * scale, letterSpacing: 0, color: _c.text, height: 1.38);
  TextStyle get bodyStrong => body.copyWith(fontWeight: FontWeight.w600, color: _c.textStrong);
  TextStyle get muted => TextStyle(fontSize: 14 * scale, letterSpacing: 0, color: _c.textMuted, height: 1.4);
  TextStyle get caption => TextStyle(fontSize: 12 * scale, letterSpacing: 0, color: _c.textMuted, height: 1.3);
  TextStyle get label =>
      _title(TextStyle(fontSize: 14 * scale, letterSpacing: 0, fontWeight: FontWeight.w600, height: 1.2));

  /// Time and ticks in a bubble.
  TextStyle get meta => TextStyle(fontSize: 11 * scale, letterSpacing: 0, color: _c.bubbleMeta, height: 1.3);

  /// Caption above a field or group: small capitals.
  TextStyle get section => TextStyle(
    fontSize: 12 * scale,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.24,
    color: _c.textMuted,
    height: 1.3,
  );
}

/// All theme tokens together. Connected to Flutter as a [ThemeExtension].
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.colors,
    this.radii = const AppRadii(),
    this.space = const AppSpacing(),
    this.brightness = Brightness.dark,
    this.textScale = 1,
    this.font,
    this.backdrop = const ChatBackdrop(),
    this.compact = false,
    this.touch = false,
    this.decor = const AppDecor(),
  });

  final AppColors colors;
  final AppRadii radii;
  final AppSpacing space;
  final Brightness brightness;

  /// Text scale (theme editor).
  final double textScale;

  /// App font (a family from `pubspec.yaml`); `null` for the system one.
  final String? font;
  final ChatBackdrop backdrop;

  /// Lower rows in the chat list: more of them fit on the screen.
  final bool compact;

  /// A phone: larger rows, buttons and text, gestures instead of a mouse.
  final bool touch;

  /// What the look of an extension draws besides colours.
  final AppDecor decor;

  /// Text on a phone is larger: it is held farther than its size suggests.
  static const _touchText = 1.12;

  /// Height of something to press: [mouse] on a computer, no less than a finger
  /// needs on a phone.
  double tapHeight(double mouse, [double finger = 48]) => touch && mouse < finger ? finger : mouse;

  AppSizes get sizes => AppSizes(touch: touch);

  /// The shadow of everything that lies over the window: menus, windows, notices.
  double get lift => 12;

  /// The same for what draws its shadow itself.
  // scale: the only shadow
  List<BoxShadow> get shadow => const [BoxShadow(color: Color(0x73000000), blurRadius: 12, offset: Offset(0, 4))];

  AppTypography get text =>
      AppTypography(colors, scale: touch ? textScale * _touchText : textScale, titleFont: decor.titleFont);

  @override
  AppTokens copyWith({
    AppColors? colors,
    AppRadii? radii,
    Brightness? brightness,
    double? textScale,
    String? font,
    ChatBackdrop? backdrop,
    bool? compact,
    bool? touch,
    AppDecor? decor,
  }) => AppTokens(
    colors: colors ?? this.colors,
    radii: radii ?? this.radii,
    space: space,
    brightness: brightness ?? this.brightness,
    textScale: textScale ?? this.textScale,
    font: font ?? this.font,
    backdrop: backdrop ?? this.backdrop,
    compact: compact ?? this.compact,
    touch: touch ?? this.touch,
    decor: decor ?? this.decor,
  );

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    return AppTokens(
      colors: AppColors.lerp(colors, other.colors, t),
      radii: AppRadii(
        base: radii.base + (other.radii.base - radii.base) * t,
        bubbleBase: radii.bubble + (other.radii.bubble - radii.bubble) * t,
      ),
      space: space,
      brightness: t < 0.5 ? brightness : other.brightness,
      textScale: textScale + (other.textScale - textScale) * t,
      font: t < 0.5 ? font : other.font,
      backdrop: t < 0.5 ? backdrop : other.backdrop,
      compact: t < 0.5 ? compact : other.compact,
      touch: t < 0.5 ? touch : other.touch,
      decor: t < 0.5 ? decor : other.decor,
    );
  }
}

/// Access to tokens: `context.tokens.colors.accent`.
extension AppTokensContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}

/// Sticker outline: white in any theme, it is sent with the picture.
const stickerOutlineColor = Color(0xFFFFFFFF);

/// How well a colour is seen on another one: from 1 (not at all) to 21 (black on white).
double contrastOf(Color a, Color b) {
  final (x, y) = (Color.alphaBlend(a, b).computeLuminance(), b.computeLuminance());
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}
