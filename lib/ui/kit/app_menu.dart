import 'dart:async';
import 'dart:math';
import 'dart:ui' show SemanticsRole;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_avatar.dart';
import 'app_back.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_rows.dart';
import 'middle.dart';

/// A context menu item.
class AppMenuItem<T> {
  const AppMenuItem(
    T this.value,
    this.label, {
    this.icon,
    this.dot,
    this.note,
    this.danger = false,
    this.selected = false,
    this.more = const [],
    this.aside,
    this.beside,
  }) : divider = false,
       child = null;

  /// Something to use right in the menu, without closing it (a slider).
  const AppMenuItem.child(Widget this.child)
    : value = null,
      label = '',
      icon = null,
      dot = null,
      note = null,
      danger = false,
      selected = false,
      more = const [],
      aside = null,
      beside = null,
      divider = false;

  /// A line between groups of items.
  const AppMenuItem.divider()
    : value = null,
      label = '',
      icon = null,
      dot = null,
      note = null,
      danger = false,
      selected = false,
      more = const [],
      aside = null,
      beside = null,
      divider = true,
      child = null;

  final T? value;
  final String label;
  final IconData? icon;

  /// Instead of an icon: a dot in the colour of a state.
  final Color? dot;

  /// What it does, under the label.
  final String? note;
  final bool danger;

  /// The present choice in a list of options.
  final bool selected;

  /// Finer choices: beside the item while the mouse is on it, or the next page of a sheet. A press on
  /// the item itself is still its own [value].
  final List<AppMenuItem<T>> more;

  /// At the end of the row, in the quiet colour (a number).
  final Widget? aside;

  /// Something to read beside the item, in place of [more]: who has read a message.
  final Widget? beside;
  final bool divider;
  final Widget? child;
}

/// Marks the routes of menus: the title bar closes them.
const _menuRoute = RouteSettings(name: 'menu');

/// On a phone the keyboard stays open under a menu: the field keeps the focus.
bool? _takesFocus(BuildContext context) => context.tokens.touch ? false : null;

/// Closes the menus on top, leaving dialogs and screens open.
void closeAppMenus(NavigatorState navigator) => navigator.popUntil((r) => r.settings.name != _menuRoute.name);

/// A context menu at [position]. Returns the chosen value.
Future<T?> showAppMenu<T>(
  BuildContext context,
  Offset position,
  List<AppMenuItem<T>> items, {
  Widget? header,
  double maxWidth = 320,
}) {
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  // The window may have its own title bar above: the point is counted from it.
  return _showMenu(
    context,
    overlay.globalToLocal(position) & const Size(1, 1),
    items,
    header: header,
    size: BoxConstraints(minWidth: min(200, maxWidth), maxWidth: maxWidth),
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
    requestFocus: _takesFocus(context),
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
  (context) => build(context, (items) => _MenuItems<T>(items: items, onPicked: (v) => Navigator.of(context).pop(v))),
);

Future<T?> _showAbove<T>(BuildContext context, Rect anchor, WidgetBuilder builder) {
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final at = overlay.globalToLocal(anchor.topLeft) & anchor.size;
  // The colours of the place it is opened from: over a stream they are dark in any theme.
  final themes = InheritedTheme.capture(from: context, to: Navigator.of(context).context);
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: false,
    routeSettings: _menuRoute,
    requestFocus: _takesFocus(context),
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x00000000),
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => themes.wrap(
      CustomSingleChildLayout(
        delegate: _AboveLayout(at),
        child: _MenuCard(child: Builder(builder: builder)),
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

/// A button with a menu that is opened in two ways: with a press, when the button asks for it, and by
/// pulling it out of the button: released over an item, it is picked. Above the button, or below where
/// there is no room above.
///
/// Not a route: a new route takes the pointer away from what is under it.
class AppPullMenu<T> extends StatefulWidget {
  const AppPullMenu({super.key, required this.items, required this.onPicked, required this.builder});

  final List<AppMenuItem<T>> items;
  final ValueChanged<T> onPicked;

  /// The button; [open] opens the menu, and closes the open one.
  final Widget Function(BuildContext context, VoidCallback open) builder;

  @override
  State<AppPullMenu<T>> createState() => _AppPullMenuState<T>();
}

class _AppPullMenuState<T> extends State<AppPullMenu<T>> {
  final _portal = OverlayPortalController();
  late List<GlobalKey> _keys;
  Rect _anchor = Rect.zero;

  /// The pointer that holds the button, where it was pressed, and whether the menu has been pulled out.
  int? _pointer;
  Offset _from = Offset.zero;
  bool _pulled = false;
  int? _lit;

  void _open() {
    final box = context.findRenderObject()! as RenderBox;
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    _keys = [for (final _ in widget.items) GlobalKey()];
    setState(() {
      _anchor = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
      _portal.show();
    });
  }

  void _close() {
    if (!_portal.isShowing) return;
    setState(() {
      _lit = null;
      _portal.hide();
    });
  }

  void _pick(T value) {
    _close();
    widget.onPicked(value);
  }

  int? _at(Offset global) {
    for (final (n, key) in _keys.indexed) {
      final box = key.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && box.size.contains(box.globalToLocal(global))) return n;
    }
    return null;
  }

  void _down(PointerDownEvent e) {
    if (e.buttons != kPrimaryButton) return;
    _pointer = e.pointer;
    _from = e.position;
    _pulled = false;
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    // Less than this is a press, the button itself takes it.
    if (!_pulled && (e.position - _from).distance <= kTouchSlop) return;
    if (!_pulled) {
      _pulled = true;
      if (!_portal.isShowing) _open();
    }
    // A mouse lights the rows by itself.
    final lit = e.kind == PointerDeviceKind.mouse ? null : _at(e.position);
    if (lit != _lit) setState(() => _lit = lit);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (!_pulled) return;
    final n = e is PointerUpEvent ? _at(e.position) : null;
    final value = n == null ? null : widget.items[n].value;
    value == null ? _close() : _pick(value);
  }

  @override
  Widget build(BuildContext context) => TapRegion(
    groupId: this,
    child: AppBack(
      enabled: _portal.isShowing,
      onBack: _close,
      child: Listener(
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (_) => CustomSingleChildLayout(
            delegate: _AboveLayout(_anchor),
            child: TapRegion(
              groupId: this,
              onTapOutside: (_) => _close(),
              child: _MenuCard(
                child: _MenuItems<T>(items: widget.items, keys: _keys, lit: _lit, onPicked: _pick),
              ),
            ),
          ),
          child: widget.builder(context, () => _portal.isShowing ? _close() : _open()),
        ),
      ),
    ),
  );
}

/// What a menu at a button lies on.
class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.colors.menu,
      elevation: t.lift,
      clipBehavior: Clip.antiAlias,
      shape: _menuShape(t),
      child: SingleChildScrollView(
        padding: _menuPadding(t),
        child: AppRows(
          pad: t.space.s,
          child: IntrinsicWidth(
            child: ConstrainedBox(constraints: const BoxConstraints(minWidth: 200, maxWidth: 320), child: child),
          ),
        ),
      ),
    );
  }
}

/// Menu items in a column.
class _MenuItems<T> extends StatelessWidget {
  const _MenuItems({required this.items, required this.onPicked, this.keys, this.lit});

  final List<AppMenuItem<T>> items;
  final ValueChanged<T> onPicked;

  /// Of the rows, to know where they are.
  final List<GlobalKey>? keys;

  /// The row under a finger that is still down.
  final int? lit;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (n, i) in items.indexed)
        if (i.divider)
          Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 2), color: _line(context.tokens))
        else if (i.child case final child?)
          child
        else
          _MenuRow<T>(i, key: keys?[n], focused: n == lit, onPicked: onPicked),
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
        child: _MenuRow<T>(widget.item, focused: _focused, onPicked: (v) => Navigator.of(context).pop<T>(v)),
      ),
    ),
  );
}

class _MenuRow<T> extends StatefulWidget {
  const _MenuRow(this.item, {super.key, required this.onPicked, this.focused = false});

  final AppMenuItem<T> item;
  final bool focused;
  final ValueChanged<T> onPicked;

  @override
  State<_MenuRow<T>> createState() => _MenuRowState<T>();
}

/// The one menu beside a row that is open. Another row takes its place at once, unless the mouse only
/// crosses that row on the way to the open menu.
abstract final class _Beside {
  static const _patience = Duration(milliseconds: 180);

  static _MenuRowState<Object?>? _row;
  static Timer? _later;

  /// The last places of the mouse over the rows.
  static final _trail = <Offset>[];

  static void overRow(_MenuRowState<Object?> row, Offset mouse) {
    _later?.cancel();
    _trail.add(mouse);
    if (_trail.length > 5) _trail.removeAt(0);
    if (_row == row) return;
    if (_heading(mouse)) {
      _later = Timer(_patience, () => _open(row));
    } else {
      _open(row);
    }
  }

  static void overMenu() {
    _later?.cancel();
    _trail.clear();
  }

  static void left() {
    _later?.cancel();
    _later = Timer(_patience, () => _open(null));
  }

  static void gone(_MenuRowState<Object?> row) {
    if (_row != row) return;
    _later?.cancel();
    _trail.clear();
    _row = null;
  }

  static void _open(_MenuRowState<Object?>? row) {
    _row?._hide();
    _row = row != null && row.mounted ? row : null;
    _row?._show();
  }

  /// The mouse is between the lines from where it was to the near corners of the open menu.
  static bool _heading(Offset mouse) {
    final menu = _row?._menuPlace;
    if (menu == null || _trail.isEmpty) return false;
    final from = _trail.first;
    final near = menu.center.dx > from.dx ? menu.left : menu.right;
    if (near == from.dx) return false;
    final part = (mouse.dx - from.dx) / (near - from.dx);
    return part > 0 &&
        mouse.dy >= from.dy + (menu.top - from.dy) * part &&
        mouse.dy <= from.dy + (menu.bottom - from.dy) * part;
  }
}

class _MenuRowState<T> extends State<_MenuRow<T>> {
  final _more = OverlayPortalController();
  final _menu = GlobalKey();
  Rect _at = Rect.zero;

  Rect? get _menuPlace => switch (_menu.currentContext?.findRenderObject()) {
    final RenderBox box when box.hasSize => box.localToGlobal(Offset.zero) & box.size,
    _ => null,
  };

  void _show() {
    final box = context.findRenderObject()! as RenderBox;
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    _at = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    _more.show();
  }

  void _hide() {
    if (_more.isShowing) _more.hide();
  }

  @override
  void dispose() {
    _Beside.gone(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.item;
    final row = _row(context);
    if (i.more.isEmpty && i.beside == null) return row;
    return MouseRegion(
      onEnter: (e) => _Beside.overRow(this, e.position),
      onHover: (e) => _Beside.overRow(this, e.position),
      onExit: (_) => _Beside.left(),
      child: OverlayPortal(
        controller: _more,
        overlayChildBuilder: (_) => CustomSingleChildLayout(
          delegate: _BesideLayout(_at, top: AppLitRow.around(context.tokens, context.tokens.space.xs).top),
          child: MouseRegion(
            key: _menu,
            onEnter: (_) => _Beside.overMenu(),
            onExit: (_) => _Beside.left(),
            child: Material(
              color: context.tokens.colors.menu,
              elevation: context.tokens.lift,
              shape: _menuShape(context.tokens),
              child: Padding(
                padding: _menuPadding(context.tokens),
                child: switch (i.beside) {
                  final beside? => SizedBox(width: 248, child: beside),
                  null => SizedBox(
                    width: 180,
                    child: _MenuItems<T>(items: i.more, onPicked: widget.onPicked),
                  ),
                },
              ),
            ),
          ),
        ),
        child: row,
      ),
    );
  }

  Widget _row(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final i = widget.item;
    // Under the mouse only the background changes.
    final fg = i.danger ? c.danger : (i.selected ? c.onRowActive : c.text);
    final light = c.textStrong.withValues(alpha: 0.09);
    final note = i.note;
    final gap = SizedBox(width: t.touch ? t.space.m : t.space.s);
    return AppLitRow(
      selected: i.selected,
      lit: light,
      onTap: () => widget.onPicked(i.value as T),
      builder: (_, hover) => Container(
        constraints: BoxConstraints(minHeight: t.sizes.row),
        padding: EdgeInsets.symmetric(
          horizontal: t.touch ? t.space.m : t.space.s,
          vertical: note == null ? 0 : t.space.s,
        ),
        // Over the colour of the chosen one.
        decoration: hover && i.selected || widget.focused
            ? BoxDecoration(color: light, borderRadius: BorderRadius.circular(t.radii.m))
            : null,
        child: Row(
          children: [
            if (i.icon != null) ...[Icon(i.icon, size: t.sizes.iconS, color: fg), gap],
            if (i.dot case final dot?) ...[AppDot(dot), gap],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: t.space.xxs,
                children: [
                  AppLine(
                    i.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (t.touch || note != null ? t.text.body : t.text.muted).copyWith(color: fg),
                  ),
                  if (note != null)
                    AppLine(
                      note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.text.caption.copyWith(
                        color: i.selected ? c.onRowActive.withValues(alpha: 0.75) : c.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (i.aside case final aside?) ...[
              gap,
              DefaultTextStyle.merge(
                style: t.text.muted.copyWith(color: i.selected ? fg : c.textMuted),
                child: aside,
              ),
            ],
            if (i.more.isNotEmpty || i.beside != null) ...[
              gap,
              Icon(AppIcons.next, size: t.sizes.iconS, color: i.selected ? fg : c.textMuted),
            ],
          ],
        ),
      ),
    );
  }
}

/// To the right of a row, or to the left of it where there is no room; the first item of the menu is in
/// line with the row.
class _BesideLayout extends SingleChildLayoutDelegate {
  const _BesideLayout(this.row, {required this.top});

  final Rect row;

  /// Above the first item.
  final double top;

  /// To the edge of the menu the row is in, and between the two menus.
  static const _gap = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final right = row.right + _gap;
    final x = right + childSize.width <= size.width - 4 ? right : row.left - _gap - childSize.width;
    return Offset(max(4, x), (row.top - top).clamp(4, max(4, size.height - childSize.height - 4)));
  }

  @override
  bool shouldRelayout(_BesideLayout old) => old.row != row || old.top != top;
}

/// A menu for a finger: large rows on a sheet from the bottom. Finer choices ([AppMenuItem.more]) are
/// its next page. Returns the chosen value.
Future<T?> showAppSheetMenu<T>(BuildContext context, {required String title, required List<AppMenuItem<T>> items}) {
  final t = context.tokens;
  return showModalBottomSheet<T>(
    context: context,
    routeSettings: _menuRoute,
    backgroundColor: t.colors.menu,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    isScrollControlled: true,
    useSafeArea: true,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(t.radii.l))),
    builder: (_) => _SheetMenu<T>(title: title, items: items),
  );
}

class _SheetMenu<T> extends StatefulWidget {
  const _SheetMenu({required this.title, required this.items});

  final String title;
  final List<AppMenuItem<T>> items;

  @override
  State<_SheetMenu<T>> createState() => _SheetMenuState<T>();
}

class _SheetMenuState<T> extends State<_SheetMenu<T>> {
  AppMenuItem<T>? _open;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final open = _open;
    return PopScope(
      canPop: open == null,
      onPopInvokedWithResult: (done, _) {
        if (!done) setState(() => _open = null);
      },
      child: SafeArea(
        top: false,
        child: AnimatedSize(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(t.space.s, t.space.s, t.space.s, t.space.m),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: t.colors.textFaint,
                      borderRadius: BorderRadius.circular(t.radii.pill),
                    ),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      if (open == null)
                        SizedBox(width: t.space.m)
                      else ...[
                        AppIconButton(
                          icon: AppIcons.back,
                          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                          onPressed: () => setState(() => _open = null),
                        ),
                        SizedBox(width: t.space.xs),
                      ],
                      Expanded(
                        child: AppLine(
                          open?.label ?? widget.title,
                          maxLines: 1,
                          style: t.text.heading.copyWith(color: t.colors.textStrong),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final i in open?.more ?? widget.items)
                  if (i.divider)
                    Container(
                      height: 1,
                      margin: EdgeInsets.symmetric(horizontal: t.space.m, vertical: t.space.xs),
                      color: _line(t),
                    )
                  else
                    _row(context, i),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, AppMenuItem<T> i) {
    final t = context.tokens;
    final c = t.colors;
    final fg = i.selected ? c.onRowActive : c.text;
    return AppLitRow(
      selected: i.selected,
      onTap: () => i.more.isEmpty ? Navigator.of(context).pop<T>(i.value) : setState(() => _open = i),
      builder: (_, _) => Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: EdgeInsets.symmetric(horizontal: t.space.m, vertical: t.space.s),
        child: Row(
          spacing: t.space.m,
          children: [
            if (i.dot case final dot?) AppDot(dot, size: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: t.space.xxs,
                children: [
                  AppLine(i.label, maxLines: 1, style: t.text.body.copyWith(color: fg)),
                  if (i.note case final note?)
                    AppLine(
                      note,
                      maxLines: 2,
                      style: t.text.muted.copyWith(
                        color: i.selected ? c.onRowActive.withValues(alpha: 0.75) : c.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            if (i.more.isNotEmpty) Icon(AppIcons.next, size: t.sizes.iconM, color: i.selected ? fg : c.textMuted),
          ],
        ),
      ),
    );
  }
}

/// A line between groups of items, seen on the colour of the menu.
Color _line(AppTokens t) => t.colors.textStrong.withValues(alpha: 0.09);
