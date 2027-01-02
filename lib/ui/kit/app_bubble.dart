import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_drag_select.dart';
import 'app_dust.dart';
import 'app_frame.dart';
import 'app_growing.dart';
import 'app_hover.dart';
import 'app_moving.dart';
import 'app_text_marks.dart';
import 'app_theme_spot.dart';
import 'middle.dart';

/// Message bubble. Own ones differ by colour, all stand on the left; on a phone
/// own ones stand on the right.
class AppBubble extends StatelessWidget {
  const AppBubble({
    super.key,
    required this.mine,
    required this.child,
    this.highlighted = false,
    this.first = true,
    this.last = true,
    this.maxWidth = width,
  });

  final bool mine;
  final Widget child;

  /// The first and the last in a bundle of consecutive messages from one
  /// person.
  final bool first;
  final bool last;

  /// Highlight (for example, chosen for a reply).
  final bool highlighted;

  /// More for a clip that plays in it.
  final double maxWidth;

  static const width = 620.0;

  /// The theme inside an own message whose text has a colour of its own.
  static final _inside = Expando<ThemeData>();

  static ThemeData _themeInside(ThemeData theme, AppTokens t, AppColors c) =>
      _inside[t] ??= theme.copyWith(extensions: [t.copyWith(colors: c)]);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final theme = Theme.of(context);
    final inside = mine ? c.insideMine : null;
    final r = Radius.circular(t.radii.bubble);
    // Messages of one bundle: corners between them are almost square, the last
    // one has a tail to the avatar.
    final joined = Radius.circular(t.radii.s);
    final tail = Radius.circular(t.radii.tail);
    final bg = mine ? c.bubbleMine : c.bubbleTheirs;
    final fg = mine ? c.bubbleTextMine : c.bubbleText;
    final radius = t.touch && mine
        ? BorderRadius.only(topLeft: r, topRight: first ? r : joined, bottomLeft: r, bottomRight: last ? tail : joined)
        : BorderRadius.only(topLeft: first ? r : joined, topRight: r, bottomLeft: last ? tail : joined, bottomRight: r);
    return AppThemeSpot(
      AppThemePart.bubbles,
      child: AppFrame(
        place: AppFramePlace.bubble,
        shown: mine && !highlighted,
        borderRadius: radius,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: maxWidth),
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppOpening.time,
          curve: AppOpening.motion,
          builder: (_, maxWidth, _) => Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            padding: EdgeInsets.symmetric(horizontal: t.space.m, vertical: t.space.s),
            decoration: BoxDecoration(
              color: bg,
              border: highlighted ? Border.all(color: c.warning, width: 2) : null,
              borderRadius: radius,
            ),
            child: Theme(
              data: inside == null ? theme : _themeInside(theme, t, inside),
              child: DefaultTextStyle.merge(
                style: t.text.body.copyWith(color: fg),
                child: IconTheme.merge(
                  data: IconThemeData(color: fg),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text inside a bubble takes its colour from the bubble.
class AppBubbleText extends StatelessWidget {
  const AppBubbleText(this.text, {super.key, this.muted = false, this.italic = false, this.small = false});

  final String text;
  final bool muted;
  final bool italic;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    final t = context.tokens;
    return AppLine(
      text,
      style: base.copyWith(
        fontSize: small ? t.text.caption.fontSize : null,
        fontStyle: italic ? FontStyle.italic : null,
        color: muted ? base.color?.withValues(alpha: 0.7) : null,
      ),
    );
  }
}

/// Emoji alone without text are large.
class AppBigEmoji extends StatelessWidget {
  const AppBigEmoji(this.text, {super.key}) : moves = false;

  /// Those that can move do.
  const AppBigEmoji.moving(this.text, {super.key}) : moves = true;

  final String text;
  final bool moves;

  static const _size = 48.0;

  Widget _still(String text) => AppLine.emoji(text, style: const TextStyle(fontSize: 40, height: 1.2));

  @override
  Widget build(BuildContext context) {
    if (!moves) return _still(text);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: context.tokens.space.xs,
      children: [
        for (final e in text.characters)
          if (e.trim().isNotEmpty)
            SizedBox.square(
              dimension: _size,
              child: AppMoving(
                child: Lottie.asset(
                  movingEmojiAsset(e),
                  decoder: LottieComposition.decodeGZip,
                  // Until it is read, and where there is no moving one.
                  frameBuilder: (_, child, composition) => composition == null ? FittedBox(child: _still(e)) : child,
                  errorBuilder: (_, _, _) => FittedBox(child: _still(e)),
                ),
              ),
            ),
      ],
    );
  }
}

/// The moving picture of an emoji (`tool/gen_moving_emoji.py`); not every one has it.
String movingEmojiAsset(String emoji) {
  // The sign "as a picture" is often left out.
  const asPicture = 0xFE0F;
  final code = [
    for (final c in emoji.runes)
      if (c != asPicture) c.toRadixString(16),
  ].join('_');
  return 'assets/emoji/animated/$code.json.gz';
}

/// A closed message: what is inside is seen only after a press.
class AppHiddenMessage extends StatelessWidget {
  const AppHiddenMessage({super.key, required this.title, required this.hint, required this.onOpen});

  final String title;
  final String hint;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => AppHover(
    borderRadius: BorderRadius.circular(context.tokens.radii.s),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    onTap: onOpen,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [AppBubbleText(title), AppBubbleText(hint, small: true, muted: true)],
      ),
    ),
  );
}

/// A mention in a text: of somebody else (coloured) or of the reader (on a filled mark).
enum AppTextCall { other, me }

/// A piece of formatted text for [AppRichText].
class AppTextPart {
  const AppTextPart(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.strike = false,
    this.code = false,
    this.spoiler = false,
    this.link = false,
    this.call,
    this.person,
  });

  final String text;
  final bool bold;
  final bool italic;
  final bool underline;
  final bool strike;
  final bool code;
  final bool spoiler;

  /// A link: underlined, a press calls [AppRichText.onLink] with this text.
  final bool link;

  /// Somebody is called by name here, or everybody at once.
  final AppTextCall? call;

  /// Who is called; a press calls [AppRichText.onPerson].
  final String? person;
}

/// Formatted message text: bold, italic, underline, strikethrough, code and
/// spoilers (hidden until pressed). The colour comes from the bubble. The text
/// can be selected; the selection goes to [onSelectionChanged].
class AppRichText extends StatefulWidget {
  const AppRichText(
    this.parts, {
    super.key,
    this.onSelectionChanged,
    this.onLink,
    this.onPerson,
    this.selectable = true,
  });

  final List<AppTextPart> parts;
  final ValueChanged<String>? onSelectionChanged;
  final ValueChanged<String>? onLink;
  final ValueChanged<String>? onPerson;

  /// Selectable with the mouse. Not while whole messages are being selected.
  final bool selectable;

  static TextStyle _style(AppTextPart p, Color fg, AppColors c, {required bool hidden}) => TextStyle(
    fontWeight: p.bold ? FontWeight.w700 : (p.call == null ? null : FontWeight.w600),
    fontStyle: p.italic ? FontStyle.italic : null,
    fontFamily: p.code ? 'monospace' : null,
    decoration: TextDecoration.combine([
      if (p.underline || p.link) TextDecoration.underline,
      if (p.strike) TextDecoration.lineThrough,
    ]),
    decorationColor: p.link ? c.link : null,
    color: hidden
        ? fg.withValues(alpha: 0)
        : switch (p.call) {
            AppTextCall.me => c.onAccent,
            // Lighter than a link: it stands on bubbles of the accent colour too.
            AppTextCall.other => Color.lerp(c.link, fg, 0.35),
            null => p.link ? c.link : null,
          },
    backgroundColor: p.code && !hidden ? fg.withValues(alpha: 0.12) : null,
  );

  @override
  State<AppRichText> createState() => _AppRichTextState();
}

class _AppRichTextState extends State<AppRichText> {
  var _revealed = false;
  final _reveal = TapGestureRecognizer();
  final _taps = <String, TapGestureRecognizer>{};

  @override
  void initState() {
    super.initState();
    _reveal.onTap = () => setState(() => _revealed = true);
  }

  @override
  void dispose() {
    _reveal.dispose();
    for (final r in _taps.values) {
      r.dispose();
    }
    super.dispose();
  }

  String get _plain => widget.parts.map((p) => p.text).join();

  /// What a press on the piece does.
  GestureRecognizer? _tap(AppTextPart p) {
    if (p.spoiler && !_revealed) return _reveal;
    final w = widget;
    final person = p.person;
    if (!p.link && (person == null || w.onPerson == null)) return null;
    return _taps.putIfAbsent(person ?? p.text, TapGestureRecognizer.new)
      ..onTap = () => person == null ? w.onLink?.call(p.text) : w.onPerson?.call(person);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final base = DefaultTextStyle.of(context).style;
    final fg = base.color ?? t.colors.text;
    final spans = [
      for (final p in widget.parts)
        TextSpan(
          text: p.text,
          recognizer: _tap(p),
          style: AppRichText._style(p, fg, t.colors, hidden: p.spoiler && !_revealed),
        ),
    ];
    final hidden = <(int, int)>[], marked = <(int, int)>[];
    var at = 0;
    for (final p in widget.parts) {
      if (p.spoiler && !_revealed) {
        hidden.add((at, at + p.text.length));
      } else if (p.call == AppTextCall.me) {
        marked.add((at, at + p.text.length));
      }
      at += p.text.length;
    }
    var text = _text(spans);
    if (marked.isNotEmpty) {
      text = AppTextMarks(parts: marked, color: t.colors.accent, radius: t.radii.s, child: text);
    }
    return hidden.isEmpty ? text : AppTextDust(parts: hidden, color: fg, child: text);
  }

  Widget _text(List<TextSpan> spans) {
    // On a phone a long press opens the message menu, so the text is not
    // selectable.
    if (!widget.selectable ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      return Text.rich(TextSpan(children: spans));
    }
    final text = SelectableText.rich(
      TextSpan(children: spans),
      // The right button opens the message menu, not the system one.
      contextMenuBuilder: null,
      onSelectionChanged: widget.onSelectionChanged == null
          ? null
          : (sel, _) => widget.onSelectionChanged!(sel.isCollapsed ? '' : sel.textInside(_plain)),
    );
    return MetaData(
      metaData: AppDragZone.text,
      child: RawGestureDetector(
        // The menu is about what is selected: the right button must not take the selection off.
        gestures: {
          EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
            () => EagerGestureRecognizer(allowedButtonsFilter: (buttons) => buttons == kSecondaryButton),
            (_) {},
          ),
        },
        child: text,
      ),
    );
  }
}

/// Bubble content: blocks from top to bottom, with time and ticks ([meta]) in
/// the bottom right corner. If the last block is text or reactions and there is
/// room to the right of its last line, the time goes on that line.
class AppBubbleContent extends StatelessWidget {
  const AppBubbleContent({
    super.key,
    required this.children,
    required this.meta,
    this.endsWithText = false,
    this.inline = false,
  });

  final List<Widget> children;
  final Widget meta;

  /// The last block is an [AppRichText]: the time can stand after its last line.
  final bool endsWithText;

  /// The last block is not text, but the time can stand beside it (reactions).
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final head = children.length > 1 ? children.sublist(0, children.length - 1) : const <Widget>[];
    return _BubbleFlow(
      text: endsWithText,
      inline: inline || endsWithText,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: head),
        if (children.isEmpty) const SizedBox.shrink() else children.last,
        meta,
      ],
    );
  }
}

class _BubbleFlow extends MultiChildRenderObjectWidget {
  const _BubbleFlow({required this.text, required this.inline, required super.children});

  final bool text;
  final bool inline;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBubbleFlow(text, inline);

  @override
  void updateRenderObject(BuildContext context, _RenderBubbleFlow r) => r.update(text, inline);
}

class _FlowData extends ContainerBoxParentData<RenderBox> {}

class _RenderBubbleFlow extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _FlowData>, RenderBoxContainerDefaultsMixin<RenderBox, _FlowData> {
  _RenderBubbleFlow(this._text, this._inline);

  bool _text;
  bool _inline;

  static const _gap = 8.0;

  void update(bool text, bool inline) {
    if (text == _text && inline == _inline) return;
    _text = text;
    _inline = inline;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FlowData) child.parentData = _FlowData();
  }

  /// How far the last line of the text in [block] goes, when it is laid out in [maxWidth]. Asked of
  /// what draws the text, so that it cannot break differently.
  static double _lastLine(RenderBox block, double maxWidth) {
    final (painter, width) = switch (_textIn(block)) {
      final RenderParagraph p => (
        TextPainter(
          text: p.text,
          textDirection: p.textDirection,
          textScaler: p.textScaler,
          locale: p.locale,
          strutStyle: p.strutStyle,
        ),
        maxWidth,
      ),
      // The cursor of selectable text takes a part of its lines.
      final RenderEditable e => (
        TextPainter(
          text: e.text,
          textDirection: e.textDirection,
          textScaler: e.textScaler,
          locale: e.locale,
          strutStyle: e.strutStyle,
        ),
        maxWidth - _caretGap - e.cursorWidth,
      ),
      _ => (null, 0.0),
    };
    if (painter == null) return 0;
    painter.layout(maxWidth: math.max(0, width));
    final lines = painter.computeLineMetrics();
    final last = lines.isEmpty ? 0.0 : lines.last.width;
    painter.dispose();
    return last + maxWidth - width;
  }

  /// What [RenderEditable] leaves beside its cursor.
  static const _caretGap = 1.0;

  static RenderBox? _textIn(RenderObject at) {
    if (at is RenderParagraph || at is RenderEditable) return at as RenderBox;
    RenderBox? found;
    at.visitChildren((child) => found ??= _textIn(child));
    return found;
  }

  Size _measure(BoxConstraints c, Size Function(RenderBox child, BoxConstraints c) lay, {bool place = false}) {
    final loose = c.loosen();
    final head = firstChild!;
    final last = childAfter(head)!;
    final meta = childAfter(last)!;
    final h = lay(head, loose);
    final l = lay(last, loose);
    final m = lay(meta, loose);
    final max = loose.maxWidth;
    final tail = _text ? _lastLine(last, max) : l.width;
    final same = _inline && tail + _gap + m.width <= max;
    final width = [h.width, l.width, m.width, if (same) tail + _gap + m.width].reduce(math.max);
    final height = h.height + (same ? math.max(l.height, m.height) : l.height + m.height + 1);
    final size = c.constrain(Size(width, height));
    if (place) {
      (head.parentData! as _FlowData).offset = Offset.zero;
      (last.parentData! as _FlowData).offset = Offset(0, h.height);
      (meta.parentData! as _FlowData).offset = Offset(size.width - m.width, size.height - m.height);
    }
    return size;
  }

  @override
  void performLayout() {
    size = _measure(constraints, (child, c) {
      child.layout(c, parentUsesSize: true);
      return child.size;
    }, place: true);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _measure(constraints, (child, c) => child.getDryLayout(c));

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}

/// A quote or reply inside a bubble: a bar on the left, name and text.
class AppBubbleQuote extends StatelessWidget {
  const AppBubbleQuote({
    super.key,
    required this.title,
    required this.text,
    this.italic = false,
    this.titleColor,
    this.onTap,
    this.lines = 1,
  });

  /// Empty: only the text is shown.
  final String title;
  final String text;
  final bool italic;
  final Color? titleColor;

  /// How many lines of the text fit.
  final int lines;

  /// Go to the message being replied to.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = DefaultTextStyle.of(context).style.color ?? t.colors.text;
    final bar = titleColor ?? fg;
    final style = t.text.muted.copyWith(color: fg, height: 1.3);
    final quote = Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.07),
        border: Border(left: BorderSide(color: bar, width: 3)),
        borderRadius: BorderRadius.horizontal(right: Radius.circular(t.radii.tail)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title.isNotEmpty)
            AppLine(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(color: bar, fontWeight: FontWeight.w600),
            ),
          AppLine(
            text,
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(color: fg.withValues(alpha: 0.75), fontStyle: italic ? FontStyle.italic : null),
          ),
        ],
      ),
    );
    if (onTap == null) return quote;
    return AppHover(borderRadius: BorderRadius.circular(context.tokens.radii.s), onTap: onTap, child: quote);
  }
}

/// A reaction inside a bubble: the emoji and avatars of those who reacted, or a
/// number if there are many. The own one is highlighted.
class AppReactionChip extends StatefulWidget {
  const AppReactionChip({
    super.key,
    required this.emoji,
    this.faces = const [],
    this.count,
    this.mine = false,
    this.onTap,
  });

  final String emoji;
  final List<Widget> faces;
  final int? count;
  final bool mine;
  final VoidCallback? onTap;

  @override
  State<AppReactionChip> createState() => _AppReactionChipState();
}

class _AppReactionChipState extends State<AppReactionChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = DefaultTextStyle.of(context).style.color ?? t.colors.text;
    final base = widget.mine ? t.colors.accent : fg.withValues(alpha: 0.12);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: t.sizes.small,
          padding: EdgeInsets.symmetric(horizontal: t.space.s),
          decoration: BoxDecoration(
            color: _hover ? Color.alphaBlend(fg.withValues(alpha: 0.08), base) : base,
            borderRadius: BorderRadius.circular(t.radii.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              AppLine.emoji(widget.emoji, style: t.text.body.copyWith(height: 1.1)),
              for (final f in widget.faces) f,
              if (widget.count != null)
                AppLine(
                  '${widget.count}',
                  style: t.text.caption.copyWith(
                    color: widget.mine ? t.colors.onAccent : fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
