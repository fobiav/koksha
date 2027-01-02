import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_avatar.dart';
import 'app_growing.dart';
import 'app_icon.dart';
import 'app_menu_area.dart';
import 'app_tooltip.dart';
import 'middle.dart';

/// Look of the timeline: bubbles (direct chats and groups) or rows, as in
/// Discord (server channels).
enum AppMessageStyle { bubbles, flat }

/// The place of one message in the timeline: avatar on the left, content,
/// highlight on hover and selection. In bubbles the avatar stands at the last
/// one of a bundle ([last]), in rows at the first ([first]).
class AppMessageRow extends StatefulWidget {
  const AppMessageRow({
    super.key,
    required this.child,
    this.avatar,
    this.style = AppMessageStyle.bubbles,
    this.first = true,
    this.last = true,
    this.wide = false,
    this.broad = false,
    this.selecting = false,
    this.selected = false,
    this.selectable = true,
    this.called = false,
    this.hoverAction,
    this.hoverSize = (closed: 0, open: Size.zero),
    this.sideTime,
    this.onTap,
    this.onMenu,
    this.mine = false,
    this.onHold,
    this.onReply,
  });

  final Widget child;
  final Widget? avatar;
  final AppMessageStyle style;
  final bool first;
  final bool last;

  /// Without a place for the avatar ("Saved messages").
  final bool wide;

  /// A clip plays in it and takes the whole width: there is no avatar beside it.
  final bool broad;

  /// Messages are being selected: a column of ticks on the left, next to the
  /// messages.
  final bool selecting;
  final bool selected;

  /// Whether this row can be selected (a call cannot, it has no tick).
  final bool selectable;

  /// The message calls the reader: the whole row is lit, with a line at its edge.
  final bool called;

  BoxDecoration _light(AppColors c, Color over) => BoxDecoration(
    color: called ? Color.alphaBlend(over, c.accent.withValues(alpha: 0.16)) : over,
    border: called ? Border(left: BorderSide(color: c.accent, width: 3)) : null,
  );

  /// A button at the corner of the message under the mouse (reaction). It opens a column upwards,
  /// or [down].
  final Widget Function({required bool down})? hoverAction;

  /// Sizes of that button and of its open column.
  final ({double closed, Size open}) hoverSize;

  /// Time on the left on hover, for rows without a header.
  final String? sideTime;
  final VoidCallback? onTap;
  final void Function(Offset position)? onMenu;

  /// On a phone own bubbles stand on the right.
  final bool mine;

  /// A phone: a long press ("select"); a tap opens [onMenu] there.
  final VoidCallback? onHold;

  /// A phone: the row was pulled to the left ("reply").
  final VoidCallback? onReply;

  @override
  State<AppMessageRow> createState() => _AppMessageRowState();
}

class _AppMessageRowState extends State<AppMessageRow> {
  bool _hover = false;

  /// Width of the tick column. There is always room for it on the right, so
  /// rows shift during selection but are not wrapped again.
  static const _checks = 32.0;

  final _link = LayerLink();
  final _anchor = GlobalKey();
  final _action = OverlayPortalController();
  bool _overAction = false;

  /// The mouse itself has moved here. When the chat is scrolled under a still mouse, the button does
  /// not come: it would only flicker.
  bool _moved = false;
  ScrollPosition? _scroll;
  double _lift = 0;
  double _room = 0;
  bool _down = false;
  Offset _toPixel = Offset.zero;
  Timer? _soon;

  /// The mouse has to stay on a message for a moment: nothing flickers while the chat is scrolled.
  static const _pause = Duration(milliseconds: 150);

  /// Where the middle of the button is: to the right of the corner and below it.
  static const _beside = 10.0;
  static const _hang = 3.0;

  /// The button is at the lower right corner of the message; at the bottom of the timeline it is
  /// higher, so as not to lie on the message field.
  void _syncAction() {
    final show = (_hover && _moved || _overAction) && !widget.selecting && widget.hoverAction != null;
    if (!show) {
      _soon?.cancel();
      _soon = null;
      // A region that goes away does not tell that the mouse has left it.
      _overAction = false;
      if (_action.isShowing) _action.hide();
    } else if (!_action.isShowing) {
      _soon ??= Timer(_pause, _showAction);
    }
  }

  void _showAction() {
    _soon = null;
    final box = _anchor.currentContext?.findRenderObject() as RenderBox?;
    final list = Scrollable.maybeOf(context)?.context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy + _hang;
    final top = list == null ? 0.0 : list.localToGlobal(Offset.zero).dy;
    final edge = list == null ? bottom : top + list.size.height;
    _lift = math.max(0, bottom - edge);
    // The column does not touch what is above the timeline.
    final above = math.max(0.0, bottom - _lift - top - context.tokens.space.xs);
    final below = math.max(0.0, edge - bottom + _lift + widget.hoverSize.closed);
    _down = above < widget.hoverSize.open.height && below > above;
    _room = math.min(_down ? below : above, widget.hoverSize.open.height);
    // Whole pixels of the screen, as for every button.
    final pixels = MediaQuery.devicePixelRatioOf(context);
    double shift(double v) => (v * pixels).roundToDouble() / pixels - v;
    final left = box.localToGlobal(Offset(box.size.width, 0)).dx + _beside - widget.hoverSize.open.width / 2;
    _toPixel = Offset(shift(left), shift(bottom - _lift));
    _action.show();
  }

  void _onScroll() {
    _moved = _overAction = false;
    _syncAction();
  }

  void _onMove() {
    if (_moved) return;
    _moved = true;
    _syncAction();
  }

  void _over({bool? row, bool? action}) {
    setState(() {
      _hover = row ?? _hover;
      _overAction = action ?? _overAction;
    });
    // The mouse goes from the message to the button within one tick: wait for
    // its end.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncAction();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll == _scroll) return;
    _scroll?.removeListener(_onScroll);
    _scroll = scroll?..addListener(_onScroll);
  }

  @override
  void didUpdateWidget(AppMessageRow old) {
    super.didUpdateWidget(old);
    if (widget.selecting != old.selecting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncAction();
      });
    }
  }

  @override
  void dispose() {
    _soon?.cancel();
    _scroll?.removeListener(_onScroll);
    super.dispose();
  }

  Widget _hanging(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: CompositedTransformFollower(
      link: _link,
      showWhenUnlinked: false,
      targetAnchor: Alignment.bottomRight,
      followerAnchor: _down ? Alignment.topCenter : Alignment.bottomCenter,
      offset: _toPixel + Offset(_beside, _hang - _lift - (_down ? widget.hoverSize.closed : 0)),
      // The place is as large as the open column from the start. If it grew with it, the buttons would
      // be painted by where the column was a frame ago, and move to their pixels only under the mouse.
      child: SizedBox(
        width: widget.hoverSize.open.width,
        height: _room,
        child: Align(
          alignment: _down ? Alignment.topCenter : Alignment.bottomCenter,
          child: MouseRegion(
            onEnter: (_) => _over(action: true),
            onExit: (_) => _over(action: false),
            child: TweenAnimationBuilder(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              builder: (_, v, child) => Opacity(
                opacity: v,
                child: Transform.scale(scale: 0.6 + 0.4 * v, child: child),
              ),
              child: widget.hoverAction?.call(down: _down),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final t = context.tokens;
    if (t.touch) return _TouchRow(w);
    final c = t.colors;
    final flat = w.style == AppMessageStyle.flat;
    // Half of the gap to the next message of the same person: the light of two rows meets in it.
    final edge = flat ? t.space.xxs : t.space.xxs / 2;
    final shift = w.selecting ? _checks : 0.0;
    final left = (w.wide ? 16.0 : (flat ? 68.0 : 60.0)) + shift;
    final color = w.selected
        ? c.accent.withValues(alpha: 0.18)
        : _hover
        ? c.text.withValues(alpha: 0.035)
        : c.text.withValues(alpha: 0);
    return Padding(
      // Together with the edges of both rows it makes the gap between people.
      padding: EdgeInsets.only(top: w.first ? t.space.m - (flat ? 0 : 2 * edge) : 0),
      child: MouseRegion(
        onEnter: (_) => _over(row: true),
        onHover: (_) => _onMove(),
        onExit: (_) {
          _moved = false;
          _soon?.cancel();
          _soon = null;
          _over(row: false);
        },
        child: AppMenuArea(
          onMenu: w.onMenu,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: w.onTap,
            child: DecoratedBox(
              decoration: w._light(c, color),
              child: _spread(
                w,
                (broad) => Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        lerpDouble(left, _margin + shift, broad)!,
                        edge,
                        lerpDouble(16 + _checks - shift, _margin, broad)!,
                        edge,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: CompositedTransformTarget(
                          link: _link,
                          child: OverlayPortal(
                            key: _anchor,
                            controller: _action,
                            overlayChildBuilder: _hanging,
                            child: AppHintsAbove(child: w.child),
                          ),
                        ),
                      ),
                    ),
                    if (w.selecting && w.selectable)
                      Positioned(
                        left: 16,
                        top: 0,
                        bottom: 0,
                        child: Icon(
                          w.selected ? AppIcons.selected : AppIcons.pending,
                          size: t.sizes.iconL,
                          color: w.selected ? c.accent : c.textMuted,
                        ),
                      ),
                    if (w.avatar != null && !w.wide && (flat ? w.first : w.last))
                      Positioned(
                        left: 16 + shift,
                        top: flat ? edge : null,
                        bottom: flat ? null : edge,
                        child: _Leaving(broad, child: w.avatar!),
                      ),
                    if (flat && !w.first && _hover && w.sideTime != null)
                      Positioned(
                        left: 16 + shift,
                        top: 0,
                        bottom: 0,
                        width: 40,
                        child: Center(
                          child: AppLine(w.sideTime!, textAlign: TextAlign.center, style: t.text.meta),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The gap on both sides of a clip that takes the whole width.
const _margin = 8.0;

/// A row in a server lies under the name and the avatar above it, so it stays where it is.
Widget _spread(AppMessageRow w, Widget Function(double broad) builder) =>
    AppOpening(open: w.broad && w.style != AppMessageStyle.flat, builder: (_, broad) => builder(broad));

/// Gives its place to a clip that opens.
class _Leaving extends StatelessWidget {
  const _Leaving(this.broad, {required this.child});

  final double broad;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: broad > 0,
    child: Opacity(opacity: (1 - 2 * broad).clamp(0, 1), child: child),
  );
}

/// The row on a phone, as in Telegram: own bubbles on the right, a tap opens the
/// menu, a long press selects, a pull to the left replies.
class _TouchRow extends StatefulWidget {
  const _TouchRow(this.row);

  final AppMessageRow row;

  @override
  State<_TouchRow> createState() => _TouchRowState();
}

class _TouchRowState extends State<_TouchRow> {
  /// How far the row is pulled, and from where it replies.
  double _pull = 0;
  bool _pulling = false;
  static const _replyAt = 52.0;
  static const _pullMax = 76.0;

  static const _checks = 36.0;

  void _move(double dx) {
    final next = (_pull - dx).clamp(0.0, _pullMax);
    if (next >= _replyAt && _pull < _replyAt) HapticFeedback.selectionClick();
    setState(() => _pull = next);
  }

  void _drop() {
    final reply = _pull >= _replyAt;
    setState(() {
      _pull = 0;
      _pulling = false;
    });
    if (reply) widget.row.onReply?.call();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.row;
    final t = context.tokens;
    final c = t.colors;
    final flat = w.style == AppMessageStyle.flat;
    final right = w.mine && !flat;
    final shift = w.selecting ? _checks : 0.0;
    final edge = flat ? t.space.xxs : t.space.xxs / 2;
    final avatar = w.avatar;
    final left = shift + (avatar == null ? 8.0 : (flat ? 60.0 : 50.0));
    final pullable = w.onReply != null && !w.selecting;
    final width = MediaQuery.sizeOf(context).width;

    final row = _spread(
      w,
      (broad) => Stack(
        children: [
          AnimatedPadding(
            // The ticks come by themselves, a clip has its own motion.
            duration: Duration(milliseconds: broad > 0 ? 0 : 120),
            padding: EdgeInsets.fromLTRB(
              right ? 8 + shift : lerpDouble(left, _margin + shift, broad)!,
              edge,
              flat ? 12 : 8,
              edge,
            ),
            child: Align(
              alignment: right ? Alignment.centerRight : Alignment.centerLeft,
              child: flat
                  ? w.child
                  : ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: lerpDouble(width * 0.82, width, broad)!),
                      child: w.child,
                    ),
            ),
          ),
          if (w.selecting && w.selectable)
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Icon(
                w.selected ? AppIcons.selected : AppIcons.pending,
                size: 24,
                color: w.selected ? c.accent : c.textMuted,
              ),
            ),
          if (avatar != null && (flat ? w.first : w.last))
            Positioned(
              left: 8 + shift,
              top: flat ? edge : null,
              bottom: flat ? null : edge,
              child: _Leaving(broad, child: avatar),
            ),
        ],
      ),
    );
    return Padding(
      // Together with the edges of both rows it makes the gap between people.
      padding: EdgeInsets.only(top: w.first ? t.space.m - (flat ? 0 : 2 * edge) : 0),
      child: AppMenuArea(
        onMenu: w.onMenu,
        onHold: w.onHold == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                w.onHold!();
              },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (d) => w.selecting ? w.onTap?.call() : w.onMenu?.call(d.globalPosition),
          onHorizontalDragStart: pullable ? (_) => setState(() => _pulling = true) : null,
          onHorizontalDragUpdate: pullable ? (d) => _move(d.delta.dx) : null,
          onHorizontalDragEnd: pullable ? (_) => _drop() : null,
          onHorizontalDragCancel: pullable ? _drop : null,
          child: DecoratedBox(
            decoration: w._light(c, c.accent.withValues(alpha: w.selected ? 0.18 : 0)),
            child: Stack(
              children: [
                if (_pull > 0)
                  Positioned(
                    right: 16,
                    top: 0,
                    bottom: 0,
                    child: Opacity(
                      opacity: (_pull / _replyAt).clamp(0, 1),
                      child: Icon(AppIcons.reply, size: 24, color: _pull >= _replyAt ? c.accent : c.textMuted),
                    ),
                  ),
                AnimatedContainer(
                  duration: _pulling ? Duration.zero : const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  transform: Matrix4.translationValues(-_pull, 0, 0),
                  child: row,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Header of a channel row: name and time.
class AppMessageHead extends StatelessWidget {
  const AppMessageHead({super.key, required this.name, required this.time, this.color, this.onTap});

  final String name;
  final String time;
  final Color? color;
  final ValueChanged<Offset>? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: 8,
      children: [
        Flexible(
          child: AppSenderName(name, color: color, style: t.text.bodyStrong, onTap: onTap),
        ),
        AppLine(time, style: t.text.caption.copyWith(color: t.colors.textFaint)),
      ],
    );
  }
}

/// The sender's name in the person's colour; a press (any button) opens the
/// person menu.
class AppSenderName extends StatelessWidget {
  const AppSenderName(this.name, {super.key, this.color, this.style, this.onTap});

  final String name;
  final Color? color;
  final TextStyle? style;
  final ValueChanged<Offset>? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final base = style ?? t.text.muted.copyWith(fontWeight: FontWeight.w600, height: 1.3);
    final text = AppLine(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: color == null ? base : base.copyWith(color: nameColor(color!, t.colors)),
    );
    final tap = onTap;
    if (tap == null) return text;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: AppMenuArea(
        onMenu: tap,
        child: GestureDetector(onTapUp: (d) => tap(d.globalPosition), child: text),
      ),
    );
  }
}

/// Start of a channel: a large icon, "Welcome" and a caption.
class AppChannelIntro extends StatelessWidget {
  const AppChannelIntro({super.key, required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: t.colors.active, shape: BoxShape.circle),
            child: Icon(icon, size: t.sizes.iconL, color: t.colors.textStrong),
          ),
          const SizedBox(height: 8),
          AppLine(title, style: t.text.title),
          const SizedBox(height: 4),
          AppLine(text, style: t.text.muted),
        ],
      ),
    );
  }
}

/// A flash around the message jumped to: lights up and fades.
class AppFlash extends StatelessWidget {
  const AppFlash({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final accent = context.tokens.colors.accent;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 1600),
      curve: Curves.easeIn,
      builder: (_, v, child) => ColoredBox(
        color: accent.withValues(alpha: 0.3 * v),
        child: child,
      ),
      child: child,
    );
  }
}
