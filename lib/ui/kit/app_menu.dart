import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'middle.dart';

/// A context menu item.
class AppMenuItem<T> {
  const AppMenuItem(T this.value, this.label, {this.icon, this.danger = false}) : divider = false, child = null;

  /// Something to use right in the menu, without closing it (a slider).
  const AppMenuItem.child(Widget this.child) : value = null, label = '', icon = null, danger = false, divider = false;

  /// A line between groups of items.
  const AppMenuItem.divider() : value = null, label = '', icon = null, danger = false, divider = true, child = null;

  final T? value;
  final String label;
  final IconData? icon;
  final bool danger;
  final bool divider;
  final Widget? child;
}

/// Marks the routes of menus: the title bar closes them.
const _menuRoute = RouteSettings(name: 'menu');

/// Closes the menus on top, leaving dialogs and screens open.
void closeAppMenus(NavigatorState navigator) => navigator.popUntil((r) => r.settings.name != _menuRoute.name);

/// A context menu at [position]. Returns the chosen value. The item under the
/// mouse is filled with the accent (a dangerous one with red).
Future<T?> showAppMenu<T>(BuildContext context, Offset position, List<AppMenuItem<T>> items, {Widget? header}) {
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  // The window may have its own title bar above: the point is counted from it.
  return _showMenu(
    context,
    overlay.globalToLocal(position) & const Size(1, 1),
    items,
    header: header,
    size: const BoxConstraints(minWidth: 200, maxWidth: 320),
  );
}

/// Options of the field [anchor]: right under it and as wide as it is, but not narrower than
/// [minWidth]. Where there is no room below, right above it.
Future<T?> showAppMenuUnder<T>(BuildContext context, Rect anchor, List<AppMenuItem<T>> items, {double minWidth = 0}) {
  const gap = 4.0, edge = 8.0;
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final field = overlay.globalToLocal(anchor.topLeft) & anchor.size;
  final height = items.length * context.tokens.tapHeight(_rowHeight, _rowHeightTouch) + 2 * _menuPadding;
  final below = overlay.size.height - field.bottom - gap - edge, above = field.top - gap - edge;
  final under = height <= below || below >= above;
  final tall = min(height, under ? below : above);
  final width = max(field.width, minWidth);
  return _showMenu(
    context,
    Rect.fromLTWH(field.left, under ? field.bottom + gap : field.top - gap - tall, field.width, 1),
    items,
    size: BoxConstraints(minWidth: width, maxWidth: width, maxHeight: tall),
  );
}

const _menuPadding = 6.0;
const _rowHeight = 34.0, _rowHeightTouch = 46.0;

/// From the left or the right side of [at], where there is more room.
Future<T?> _showMenu<T>(
  BuildContext context,
  Rect at,
  List<AppMenuItem<T>> items, {
  Widget? header,
  required BoxConstraints size,
}) {
  final t = context.tokens;
  final c = t.colors;
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  return showMenu<T>(
    context: context,
    routeSettings: _menuRoute,
    color: c.menu,
    elevation: 12,
    menuPadding: const EdgeInsets.all(_menuPadding),
    constraints: size,
    // The usual animation is the longer the more items there are.
    popUpAnimationStyle: AnimationStyle.noAnimation,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(t.radii.m),
      side: BorderSide(color: c.border),
    ),
    position: RelativeRect.fromRect(at, Offset.zero & overlay.size),
    items: [
      if (header != null) PopupMenuItem<T>(enabled: false, child: header),
      for (final i in items)
        if (i.divider)
          PopupMenuItem<T>(
            enabled: false,
            height: 9,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Container(height: 1, color: c.border),
          )
        else if (i.child case final child?)
          _MenuChild<T>(child)
        else
          PopupMenuItem<T>(value: i.value, height: 34, padding: EdgeInsets.zero, child: _MenuRow(i)),
    ],
  );
}

/// The same menu above the button [anchor] (or below, where there is more room),
/// never over it.
Future<T?> showAppMenuAbove<T>(BuildContext context, Rect anchor, List<AppMenuItem<T>> items) =>
    showAppLiveMenuAbove<T>(context, anchor, (_, menu) => menu(items));

/// The same for items that may still change: [build] makes the menu of them and
/// is free to do it again.
Future<T?> showAppLiveMenuAbove<T>(
  BuildContext context,
  Rect anchor,
  Widget Function(BuildContext context, Widget Function(List<AppMenuItem<T>> items) menu) build,
) => _showAbove<T>(
  context,
  anchor,
  (context) => IntrinsicWidth(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 200, maxWidth: 320),
      child: build(context, (items) => _MenuItems<T>(items: items, onPicked: (v) => Navigator.of(context).pop(v))),
    ),
  ),
);

Future<T?> _showAbove<T>(BuildContext context, Rect anchor, WidgetBuilder builder) {
  final t = context.tokens;
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final at = overlay.globalToLocal(anchor.topLeft) & anchor.size;
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: false,
    routeSettings: _menuRoute,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x00000000),
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => CustomSingleChildLayout(
      delegate: _AboveLayout(at),
      child: Material(
        color: t.colors.menu,
        elevation: 12,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radii.m),
          side: BorderSide(color: t.colors.border),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(6),
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

/// Centred over the anchor and inside the window: above it, or below if there is
/// more room there. What does not fit scrolls.
class _AboveLayout extends SingleChildLayoutDelegate {
  const _AboveLayout(this.anchor);

  final Rect anchor;

  static const _gap = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => BoxConstraints(
    maxWidth: max(0, constraints.maxWidth - 2 * _gap),
    maxHeight: max(0, max(anchor.top, constraints.maxHeight - anchor.bottom) - 2 * _gap),
  );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (anchor.center.dx - childSize.width / 2).clamp(_gap, max(_gap, size.width - childSize.width - _gap)),
    childSize.height + 2 * _gap <= anchor.top ? anchor.top - _gap - childSize.height : anchor.bottom + _gap,
  );

  @override
  bool shouldRelayout(_AboveLayout old) => old.anchor != anchor;
}

/// Menu items in a column.
class _MenuItems<T> extends StatelessWidget {
  const _MenuItems({required this.items, required this.onPicked});

  final List<AppMenuItem<T>> items;
  final ValueChanged<T> onPicked;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final i in items)
        if (i.divider)
          Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 4), color: context.tokens.colors.border)
        else if (i.child case final child?)
          child
        else
          GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => onPicked(i.value as T), child: _MenuRow(i)),
    ],
  );
}

/// A menu in place, not shown as a route: an input field holds it (right button
/// in text).
class AppMenuPanel<T> extends StatelessWidget {
  const AppMenuPanel({super.key, required this.anchor, required this.items, required this.onPicked});

  /// The window point to open at.
  final Offset anchor;
  final List<AppMenuItem<T>> items;
  final ValueChanged<T> onPicked;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final overlay = Overlay.of(context).context.findRenderObject();
    final at = overlay is RenderBox ? overlay.globalToLocal(anchor) : anchor;
    return CustomSingleChildLayout(
      delegate: DesktopTextSelectionToolbarLayoutDelegate(anchor: at),
      child: SizedBox(
        width: 260,
        child: Material(
          color: t.colors.menu,
          elevation: 12,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.radii.m),
            side: BorderSide(color: t.colors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: _MenuItems<T>(items: items, onPicked: onPicked),
          ),
        ),
      ),
    );
  }
}

/// A menu entry that presses do not close.
class _MenuChild<T> extends PopupMenuEntry<T> {
  const _MenuChild(this.child);

  final Widget child;

  @override
  double get height => 52;

  @override
  bool represents(T? value) => false;

  @override
  State<_MenuChild<T>> createState() => _MenuChildState<T>();
}

class _MenuChildState<T> extends State<_MenuChild<T>> {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 260,
    child: Padding(padding: const EdgeInsets.fromLTRB(10, 6, 0, 2), child: widget.child),
  );
}

class _MenuRow extends StatefulWidget {
  const _MenuRow(this.item);

  final AppMenuItem<Object?> item;

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final i = widget.item;
    final fg = _hover ? c.onAccent : (i.danger ? c.danger : c.text);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Container(
        height: t.tapHeight(_rowHeight, _rowHeightTouch),
        padding: EdgeInsets.symmetric(horizontal: t.touch ? 14 : 10),
        decoration: BoxDecoration(
          color: _hover ? (i.danger ? c.danger : c.accent) : null,
          borderRadius: BorderRadius.circular(t.radii.s),
        ),
        child: Row(
          children: [
            if (i.icon != null) ...[
              Icon(i.icon, size: t.touch ? 22 : 18, color: fg),
              SizedBox(width: t.touch ? 16 : t.space.s),
            ],
            Expanded(
              child: AppLine(
                i.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (t.touch ? t.text.body : t.text.muted).copyWith(color: fg, height: 1.2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
