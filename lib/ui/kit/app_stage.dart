import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/themes.dart';
import '../theme/tokens.dart';
import 'app_drag_shield.dart';
import 'app_flight.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_idle.dart';
import 'app_round_button.dart';
import 'app_scroll_row.dart';
import 'app_theme_spot.dart';
import 'middle.dart';

/// The call stage in the colours of the theme: tiles and a row of round buttons
/// at the bottom. With `onResize` the bottom edge can be dragged.
///
/// [over]: one tile takes the whole stage, the title and the buttons lie over it
/// and hide while the mouse rests. With [picture] there is a video in that tile,
/// so what lies over it is light on dark in any theme.
class AppStage extends StatelessWidget {
  const AppStage({
    super.key,
    required this.child,
    this.over = false,
    this.picture = true,
    this.title,
    this.titleHeight = 0,
    this.titleStays = false,
    this.header = const [],
    this.notes = const [],
    this.buttons = const [],
    this.corner,
    this.above,
    this.buttonsBottom = 0,
    this.height,
    this.onResize,
    this.onResizeEnd,
  });

  final Widget child;
  final bool over;
  final bool picture;

  /// The title of the chat, shown here only with [over].
  final Widget? title;
  final double titleHeight;

  /// The title is in use (search): it does not hide.
  final bool titleStays;

  /// Rows above the tiles: requests. They never hide.
  final List<Widget> header;

  /// Short marks in the corner: "Recording". They never hide.
  final List<AppStageNote> notes;

  final List<Widget> buttons;

  /// What the whole stage can do, in its top right corner. A grid of tiles leaves it free
  /// ([AppStageGrid.corner]).
  final AppStageCorner? corner;

  /// A row over the buttons (drawing tools, the lenses of a phone), hides with them.
  final Widget? above;

  /// With [over]: how much the strip of small tiles takes below the buttons.
  final double buttonsBottom;

  /// `null`: all available space.
  final double? height;
  final ValueChanged<double>? onResize;
  final VoidCallback? onResizeEnd;

  /// From the buttons to the bottom edge, the same whatever is on the stage.
  static const _buttonsBottom = 16.0;

  @override
  Widget build(BuildContext context) {
    // Always one row, smaller when it does not fit.
    final touch = context.tokens.touch;
    final only = Padding(
      padding: EdgeInsets.symmetric(horizontal: touch ? 12 : 8),
      child: AppRoundRow(buttons: buttons, gap: touch ? 12 : 8),
    );
    final row = above == null ? only : Column(mainAxisSize: MainAxisSize.min, spacing: 8, children: [above!, only]);
    final own = context.tokens;
    final dark = over && picture;
    final light = dark && own.brightness == Brightness.light;
    final colors = own.colors;
    final stage = Theme(
      data: light
          ? buildThemeData(
              own.copyWith(
                brightness: Brightness.dark,
                colors: tokensFor(AppThemeId.dark).colors.withOverrides({
                  'accent': colors.accent,
                  'accentHover': colors.accentHover,
                  'onAccent': colors.onAccent,
                  'success': colors.success,
                  'danger': colors.danger,
                }),
              ),
            )
          : Theme.of(context),
      child: Container(
        color: dark ? const Color(0xFF000000) : colors.stage,
        height: height,
        // The edge that is dragged lies over the picture and takes no space.
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppIdle(
              enabled: over,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final h in header) Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 0), child: h),
                  Expanded(
                    // The video stays the same widget however the stage looks.
                    key: const ValueKey('stage'),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        child,
                        if (over && title != null)
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 0,
                            height: titleHeight,
                            child: AppIdleFade(
                              enabled: !titleStays,
                              child: ColoredBox(color: dark ? const Color(0xB3000000) : colors.surface, child: title),
                            ),
                          ),
                        if (notes.isNotEmpty)
                          Builder(
                            builder: (context) => AnimatedPositioned(
                              duration: const Duration(milliseconds: 150),
                              left: 8,
                              top: 8 + (over && (titleStays || AppIdle.shownOf(context)) ? titleHeight : 0),
                              child: IgnorePointer(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 4,
                                  children: [for (final n in notes) _note(context, n)],
                                ),
                              ),
                            ),
                          ),
                        if (corner case final corner?) Positioned(right: 8, top: 8, child: corner),
                        if (over && buttons.isNotEmpty)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: _buttonsBottom + buttonsBottom,
                            child: Center(child: AppIdleFade(child: row)),
                          ),
                      ],
                    ),
                  ),
                  if (!over && buttons.isNotEmpty)
                    Padding(padding: const EdgeInsets.fromLTRB(0, 8, 0, _buttonsBottom), child: row),
                ],
              ),
            ),
            if (onResize case final resize?)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: context.tokens.touch ? _buttonsBottom : 6,
                child: AppResizeEdge(axis: Axis.vertical, onDrag: resize, onEnd: () => onResizeEnd?.call()),
              ),
          ],
        ),
      ),
    );
    return AppThemeSpot(AppThemePart.call, child: stage);
  }

  Widget _note(BuildContext context, AppStageNote n) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: const Color(0xAA000000), borderRadius: BorderRadius.circular(t.radii.s)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (n.icon case final icon?)
            Icon(icon, size: t.sizes.iconS, color: n.danger ? t.colors.danger : const Color(0xFFFFFFFF)),
          AppLine(n.text, style: t.text.caption.copyWith(color: const Color(0xFFFFFFFF))),
        ],
      ),
    );
  }
}

/// A short mark on the stage.
class AppStageNote {
  const AppStageNote(this.text, {this.icon, this.danger = false});

  final String text;
  final IconData? icon;
  final bool danger;
}

/// A button in the corner of the stage, like the ones of a stream.
class AppStageCorner extends StatelessWidget {
  const AppStageCorner({super.key, required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  static const size = 36.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: tooltip,
      child: AppInk(
        color: t.colors.surface,
        borderRadius: BorderRadius.circular(t.radii.m),
        tooltip: tooltip,
        onTap: onPressed,
        child: SizedBox.square(
          dimension: size,
          child: Icon(
            icon,
            size: centredIcon(context, box: size, icon: 20),
            color: t.colors.textStrong,
          ),
        ),
      ),
    );
  }
}

/// 16:9 tiles of one size, the largest that fit. With [onMove] they are dragged to other places.
class AppStageGrid extends StatefulWidget {
  const AppStageGrid({super.key, required this.children, this.maxWidth = 480, this.corner = false, this.onMove});

  /// With a key each, so that they are told apart when moved.
  final List<Widget> children;

  /// Of one tile: people without a picture need no more, streams take all.
  final double maxWidth;

  /// There is a button in the corner of the stage: no tile lies under it.
  final bool corner;

  /// A tile was dragged to the place of another one; called at once, while it is still held.
  final void Function(int from, int to)? onMove;

  static const _gap = 8.0;

  /// In a narrower stage the button takes a row above the tiles, not the sides.
  static const _narrow = 480.0;

  /// Columns and width of the largest tiles that fit.
  static (int, double) _fit(int n, Size box, double maxWidth) {
    var (best, width) = (1, 0.0);
    for (var cols = 1; cols <= n; cols++) {
      final rows = (n / cols).ceil();
      final w = (box.width - _gap * (cols - 1)) / cols;
      final h = (box.height - _gap * (rows - 1)) / rows;
      final fits = min(w, h * 16 / 9);
      if (fits > width) (best, width) = (cols, fits);
    }
    width = width.clamp(0, maxWidth).floorToDouble();
    // Small ones stand in as few rows as there is room for.
    final most = ((box.width + _gap) / (width + _gap)).floor().clamp(best, max(best, n)).toInt();
    return (most, width);
  }

  /// Places of [n] tiles in [room], a last row that is not full in the middle.
  static (int, List<Rect>) _places(int n, Rect room, double maxWidth) {
    final (cols, w) = _fit(n, room.size, maxWidth);
    final h = w * 9 / 16, rows = (n / cols).ceil();
    final top = room.center.dy - (rows * (h + _gap) - _gap) / 2;
    return (
      cols,
      [
        for (var i = 0; i < n; i++)
          () {
            final row = i ~/ cols, inRow = min(cols, n - row * cols);
            final left = room.center.dx - (inRow * (w + _gap) - _gap) / 2;
            return Rect.fromLTWH(left + (i % cols) * (w + _gap), top + row * (h + _gap), w, h);
          }(),
      ],
    );
  }

  @override
  State<AppStageGrid> createState() => _AppStageGridState();
}

class _AppStageGridState extends State<AppStageGrid> {
  /// The tile being dragged, where it is held and where the mouse is.
  Key? _held;
  Offset _grip = Offset.zero, _mouse = Offset.zero;

  List<Rect> _places = const [];

  int? _at(Offset p) {
    final i = _places.indexWhere((r) => r.contains(p));
    return i < 0 ? null : i;
  }

  int _heldIndex() => widget.children.indexWhere((c) => c.key == _held);

  void _start(DragStartDetails d) {
    final i = _at(d.localPosition);
    if (i == null || i >= widget.children.length) return;
    setState(() {
      _held = widget.children[i].key;
      _grip = d.localPosition - _places[i].topLeft;
      _mouse = d.localPosition;
    });
  }

  void _drag(DragUpdateDetails d) {
    if (_held == null) return;
    setState(() => _mouse = d.localPosition);
    // By the places, which stand still, not by the tiles, which are on their way.
    final from = _heldIndex(), to = _at(d.localPosition);
    if (from >= 0 && to != null && to != from) widget.onMove!(from, to);
  }

  void _drop() {
    if (_held != null) setState(() => _held = null);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: LayoutBuilder(
      builder: (context, box) {
        // The place of the button is left free always, not only when a tile reaches it: otherwise the
        // tiles jump while the stage is resized.
        const button = AppStageCorner.size;
        final free = switch (widget.corner) {
          false => EdgeInsets.zero,
          true when box.maxWidth < AppStageGrid._narrow => const EdgeInsets.only(top: button),
          true => const EdgeInsets.symmetric(horizontal: button),
        };
        final children = widget.children;
        final (cols, places) = AppStageGrid._places(
          children.length,
          free.deflateRect(Offset.zero & box.biggest),
          widget.maxWidth,
        );
        _places = places;
        final held = _held == null ? -1 : _heldIndex();
        final movable = widget.onMove != null && children.length > 1;
        return GestureDetector(
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: movable ? _start : null,
          onPanUpdate: movable ? _drag : null,
          onPanEnd: movable ? (_) => _drop() : null,
          onPanCancel: movable ? _drop : null,
          child: AppArrangement(
            value: (cols, [for (final c in children) c.key].join()),
            child: Stack(
              children: [
                // The order is the same whatever is held, the held one is above all.
                for (final (i, c) in children.indexed)
                  if (i != held) Positioned.fromRect(key: _placeKey(c), rect: places[i], child: c),
                if (held >= 0)
                  Positioned.fromRect(
                    key: _placeKey(children[held]),
                    rect: (_mouse - _grip) & places[held].size,
                    child: AppArrangement(value: null, child: Opacity(opacity: 0.8, child: children[held])),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );

  static Key? _placeKey(Widget c) => c.key == null ? null : ValueKey(c.key);
}

/// One large tile and a strip of the rest under it. [edge]: without margins, the
/// picture takes all the space.
class AppStageFocus extends StatelessWidget {
  const AppStageFocus({
    super.key,
    required this.main,
    this.strip = const [],
    this.edge = false,
    this.stripHidden = false,
    this.stripTooltip = '',
    this.onStrip,
  });

  /// What the strip takes at the bottom.
  static const stripHeight = 92.0 + 16;

  final bool edge;

  final Widget main;
  final List<Widget> strip;

  /// Only the large tile is seen; the arrow in the corner ([onStrip],
  /// [stripTooltip]) hides the strip and brings it back.
  final bool stripHidden;
  final String stripTooltip;
  final VoidCallback? onStrip;

  @override
  Widget build(BuildContext context) => AppArrangement(
    value: main.key ?? 0,
    child: Padding(
      padding: EdgeInsets.all(edge ? 0 : 8),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                fit: StackFit.expand,
                children: [
                  main,
                  if (strip.isNotEmpty && onStrip != null)
                    Positioned(
                      right: 8,
                      // In a narrow stage the buttons of the call take the whole row: above them.
                      bottom: edge && box.maxWidth < 760 ? 72 : 8,
                      child: AppIdleFade(
                        child: AppRoundButton(
                          icon: stripHidden ? AppIcons.collapse : AppIcons.chevronDown,
                          tooltip: stripTooltip,
                          size: 28,
                          onPressed: onStrip,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (strip.isNotEmpty && !stripHidden)
            Container(
              height: edge ? stripHeight : stripHeight - 8,
              padding: EdgeInsets.only(top: 8, bottom: edge ? 8 : 0),
              child: Center(
                child: AppScrollRow(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  gap: 8,
                  children: [for (final s in strip) SizedBox(width: 150, height: 92, child: s)],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A message in the middle of the stage: title, explanation and an action
/// ("Join").
class AppStageMessage extends StatelessWidget {
  const AppStageMessage({super.key, this.title, required this.text, this.top, this.action});

  final String? title;
  final String text;
  final Widget? top;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens.text;
    final c = context.tokens.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            if (title case final x?) AppLine(x, style: t.display.copyWith(color: c.textStrong)),
            ?top,
            AppLine(
              text,
              style: t.body.copyWith(color: c.textMuted),
              textAlign: TextAlign.center,
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
