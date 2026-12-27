import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_frame.dart';
import 'app_menu_area.dart';
import 'app_press_area.dart';

/// How rows that light up under the mouse stand in what holds them. The light is wider than the text of
/// the row, so in a window or a card it goes into the padding around: the text of the row stays in line
/// with everything above and below it, and the light never reaches the edge.
class AppRows extends InheritedWidget {
  const AppRows({super.key, required this.pad, this.hang = 0, required super.child});

  /// For what lies on [padding] of a window or a card: 4 are left between the light and the edge.
  factory AppRows.inside(BuildContext context, {required double padding, required Widget child}) {
    final t = context.tokens;
    final hang = (padding - t.space.xs).clamp(0.0, t.space.m);
    return AppRows(pad: hang, hang: hang, child: child);
  }

  /// From the light to the text of a row.
  final double pad;

  /// How far the light goes out of the place given to the row.
  final double hang;

  static ({double pad, double hang}) of(BuildContext context) {
    final rows = context.dependOnInheritedWidgetOfExactType<AppRows>();
    return rows == null ? (pad: context.tokens.space.m, hang: 0) : (pad: rows.pad, hang: rows.hang);
  }

  @override
  bool updateShouldNotify(AppRows old) => old.pad != pad || old.hang != hang;
}

/// Gives a row (or a whole list that scrolls and cuts what is outside of it) the padding around it.
class AppRowHang extends StatelessWidget {
  const AppRowHang({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final (:pad, :hang) = AppRows.of(context);
    if (hang == 0) return child;
    return _Hang(
      hang: hang,
      child: AppRows(pad: pad, child: child),
    );
  }
}

class _Hang extends SingleChildRenderObjectWidget {
  const _Hang({required this.hang, required Widget super.child});

  final double hang;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderHang(hang);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) => (renderObject as _RenderHang).hang = hang;
}

class _RenderHang extends RenderShiftedBox {
  _RenderHang(this._hang) : super(null);

  double _hang;
  set hang(double value) {
    if (value == _hang) return;
    _hang = value;
    markNeedsLayout();
  }

  BoxConstraints _wide(BoxConstraints c) =>
      c.copyWith(minWidth: c.minWidth + 2 * _hang, maxWidth: c.maxWidth + 2 * _hang);

  Size _own(Size child, BoxConstraints c) => c.constrain(Size(child.width - 2 * _hang, child.height));

  @override
  double computeMinIntrinsicWidth(double height) => super.computeMinIntrinsicWidth(height) - 2 * _hang;

  @override
  double computeMaxIntrinsicWidth(double height) => super.computeMaxIntrinsicWidth(height) - 2 * _hang;

  @override
  double computeMinIntrinsicHeight(double width) => super.computeMinIntrinsicHeight(width + 2 * _hang);

  @override
  double computeMaxIntrinsicHeight(double width) => super.computeMaxIntrinsicHeight(width + 2 * _hang);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _own(child?.getDryLayout(_wide(constraints)) ?? Size.zero, constraints);

  @override
  void performLayout() {
    final child = this.child!..layout(_wide(constraints), parentUsesSize: true);
    (child.parentData! as BoxParentData).offset = Offset(-_hang, 0);
    size = _own(child.size, constraints);
  }

  /// The edges of the light are pressed too.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (position.dy < 0 || position.dy >= size.height) return false;
    if (position.dx < -_hang || position.dx >= size.width + _hang) return false;
    if (!hitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}

/// A row that lights up under the mouse and may be the chosen one. Every row of a list or a menu is one:
/// it keeps its distance to the rows around it by itself, so two lights never touch. The gap belongs to
/// the rows too: a press there is not lost.
class AppLitRow extends StatefulWidget {
  const AppLitRow({
    super.key,
    required this.builder,
    this.onTap,
    this.onMenu,
    this.selected = false,
    this.flat = false,
    this.cursor,
    this.lit,
    this.chosen,
  });

  /// `hover`: the mouse is over the row.
  final Widget Function(BuildContext context, bool hover) builder;

  /// `null`: nothing to press, no light.
  final VoidCallback? onTap;

  /// The right mouse button or a long press, at the point of the press.
  final ValueChanged<Offset>? onMenu;
  final bool selected;

  /// From edge to edge without corners and gaps: the lists of a phone.
  final bool flat;

  /// `null`: the usual one for what can be pressed.
  final MouseCursor? cursor;

  /// The colours under the mouse and of the chosen row; `null`: those of the theme.
  final Color? lit;
  final Color? chosen;

  /// Above and below every row.
  static double _half(AppTokens t) => t.space.xxs;

  /// From one row to the next.
  static double gap(AppTokens t) => 2 * _half(t);

  /// Around a list of rows, so that [edge] is left from the lights to the edges.
  static EdgeInsets around(AppTokens t, double edge) =>
      EdgeInsets.symmetric(horizontal: edge, vertical: edge - _half(t));

  @override
  State<AppLitRow> createState() => _AppLitRowState();
}

class _AppLitRowState extends State<AppLitRow> {
  bool _hover = false;

  void _set(bool on) {
    if (mounted && _hover != on) setState(() => _hover = on);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final t = context.tokens;
    final c = t.colors;
    final lit = w.lit ?? c.rowHover;
    final radius = w.flat ? null : BorderRadius.circular(t.radii.m);
    return MouseRegion(
      cursor: w.cursor ?? (w.onTap == null ? MouseCursor.defer : SystemMouseCursors.click),
      onEnter: (_) => _set(true),
      onExit: (_) => _set(false),
      child: AppMenuArea(
        onMenu: w.onMenu,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: w.onTap,
          onTapDown: t.touch && w.onTap != null ? (_) => _set(true) : null,
          onTapUp: t.touch && w.onTap != null ? (_) => _set(false) : null,
          onTapCancel: t.touch && w.onTap != null ? () => _set(false) : null,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: w.flat ? 0 : AppLitRow._half(t)),
            child: AppPressArea(
              borderRadius: radius,
              pressable: w.onTap != null,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: w.selected
                      ? w.chosen ?? c.rowActive
                      : (_hover && w.onTap != null ? lit : lit.withValues(alpha: 0)),
                  borderRadius: radius,
                ),
                child: AppFrame(
                  place: AppFramePlace.row,
                  shown: w.selected,
                  borderRadius: radius ?? BorderRadius.zero,
                  child: w.builder(context, _hover),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
