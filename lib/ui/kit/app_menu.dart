import 'dart:math';
import 'dart:ui' show SemanticsRole;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_rows.dart';
import 'middle.dart';

/// A context menu item.
class AppMenuItem<T> {
  const AppMenuItem(T this.value, this.label, {this.icon, this.danger = false, this.selected = false})
    : divider = false,
      child = null;

  /// Something to use right in the menu, without closing it (a slider).
  const AppMenuItem.child(Widget this.child)
    : value = null,
      label = '',
      icon = null,
      danger = false,
      selected = false,
      divider = false;

  /// A line between groups of items.
  const AppMenuItem.divider()
    : value = null,
      label = '',
      icon = null,
      danger = false,
      selected = false,
      divider = true,
      child = null;

  final T? value;
  final String label;
  final IconData? icon;
  final bool danger;

  /// The present choice in a list of options.
  final bool selected;
  final bool divider;
  final Widget? child;
}

/// Marks the routes of menus: the title bar closes them.
const _menuRoute = RouteSettings(name: 'menu');

/// Closes the menus on top, leaving dialogs and screens open.
void closeAppMenus(NavigatorState navigator) => navigator.popUntil((r) => r.settings.name != _menuRoute.name);

/// A context menu at [position]. Returns the chosen value.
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
  final gap = context.tokens.space.xs, edge = context.tokens.space.s;
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final field = overlay.globalToLocal(anchor.topLeft) & anchor.size;
  final t = context.tokens;
  final height = items.length * (t.sizes.row + AppLitRow.gap(t)) + _menuPadding(t).vertical;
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

/// From the lights to the edge of a menu.
EdgeInsets _menuPadding(AppTokens t) => AppLitRow.around(t, t.space.xs);

/// The look of every menu.
ShapeBorder _menuShape(AppTokens t) => RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radii.l));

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
    elevation: t.lift,
    menuPadding: _menuPadding(t),
    constraints: size,
    // The usual animation is the longer the more items there are.
    popUpAnimationStyle: AnimationStyle.noAnimation,
    shape: _menuShape(t),
    position: RelativeRect.fromRect(at, Offset.zero & overlay.size),
    items: [
      if (header != null) PopupMenuItem<T>(enabled: false, padding: EdgeInsets.all(t.space.s), child: header),
      for (final i in items)
        if (i.divider)
          PopupMenuItem<T>(
            enabled: false,
            height: 5,
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Container(height: 1, color: _line(t)),
          )
        else if (i.child case final child?)
          _MenuChild<T>(child)
        else
          _MenuPick<T>(i),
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
  // The colours of the place it is opened from: over a stream they are dark in any theme.
  final themes = InheritedTheme.capture(from: context, to: Navigator.of(context).context);
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: false,
    routeSettings: _menuRoute,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x00000000),
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => themes.wrap(
      CustomSingleChildLayout(
        delegate: _AboveLayout(at),
        child: Material(
          color: t.colors.menu,
          elevation: t.lift,
          clipBehavior: Clip.antiAlias,
          shape: _menuShape(t),
          child: SingleChildScrollView(
            padding: _menuPadding(t),
            child: AppRows(
              pad: t.space.s,
              child: Builder(builder: builder),
            ),
          ),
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

  static const _gap = 4.0;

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
          Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 2), color: _line(context.tokens))
        else if (i.child case final child?)
          child
        else
          _MenuRow(i, onTap: () => onPicked(i.value as T)),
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
          elevation: t.lift,
          shape: _menuShape(t),
          child: Padding(
            padding: _menuPadding(t),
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
  double get height => 56;

  @override
  bool represents(T? value) => false;

  @override
  State<_MenuChild<T>> createState() => _MenuChildState<T>();
}

class _MenuChildState<T> extends State<_MenuChild<T>> {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 260,
    child: Padding(padding: EdgeInsets.all(context.tokens.space.s), child: widget.child),
  );
}

/// An item of a menu shown as a route: a press closes the menu with its value.
class _MenuPick<T> extends PopupMenuEntry<T> {
  const _MenuPick(this.item);

  final AppMenuItem<T> item;

  @override
  double get height => 40;

  @override
  bool represents(T? value) => value == item.value;

  @override
  State<_MenuPick<T>> createState() => _MenuPickState<T>();
}

class _MenuPickState<T> extends State<_MenuPick<T>> {
  /// Reached with the keyboard.
  bool _focused = false;

  void _pick() => Navigator.of(context).pop<T>(widget.item.value);

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    onShowFocusHighlight: (on) => setState(() => _focused = on),
    actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _pick())},
    child: MergeSemantics(
      child: Semantics(
        role: SemanticsRole.menuItem,
        button: true,
        child: _MenuRow(widget.item, focused: _focused, onTap: _pick),
      ),
    ),
  );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.item, {required this.onTap, this.focused = false});

  final AppMenuItem<Object?> item;
  final bool focused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final i = item;
    // Under the mouse only the background changes.
    final fg = i.danger ? c.danger : (i.selected ? c.onRowActive : c.text);
    final light = c.textStrong.withValues(alpha: 0.09);
    return AppLitRow(
      selected: i.selected,
      lit: light,
      onTap: onTap,
      builder: (_, hover) => Container(
        height: t.sizes.row,
        padding: EdgeInsets.symmetric(horizontal: t.touch ? t.space.m : t.space.s),
        // Over the colour of the chosen one.
        decoration: hover && i.selected || focused
            ? BoxDecoration(color: light, borderRadius: BorderRadius.circular(t.radii.m))
            : null,
        child: Row(
          children: [
            if (i.icon != null) ...[
              Icon(i.icon, size: t.sizes.iconS, color: fg),
              SizedBox(width: t.touch ? t.space.m : t.space.s),
            ],
            Expanded(
              child: AppLine(
                i.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (t.touch ? t.text.body : t.text.muted).copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A line between groups of items, seen on the colour of the menu.
Color _line(AppTokens t) => t.colors.textStrong.withValues(alpha: 0.09);
