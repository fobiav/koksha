import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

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

/// A context menu at [position]. Returns the chosen value. The item under the
/// mouse is filled with the accent (a dangerous one with red).
///
/// [width]: exactly this wide (options of a field).
Future<T?> showAppMenu<T>(
  BuildContext context,
  Offset position,
  List<AppMenuItem<T>> items, {
  Widget? header,
  double? width,
}) {
  final t = context.tokens;
  final c = t.colors;
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  // The window may have its own title bar above: the point is counted from it.
  final at = overlay.globalToLocal(position);
  return showMenu<T>(
    context: context,
    color: c.menu,
    elevation: 12,
    menuPadding: const EdgeInsets.all(6),
    constraints: BoxConstraints(minWidth: width ?? 200, maxWidth: width ?? 320),
    // The usual animation is the longer the more items there are.
    popUpAnimationStyle: AnimationStyle.noAnimation,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(t.radii.m),
      side: BorderSide(color: c.border),
    ),
    position: RelativeRect.fromRect(at & const Size(1, 1), Offset.zero & overlay.size),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final i in items)
                  if (i.divider)
                    Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 4), color: t.colors.border)
                  else if (i.child case final child?)
                    child
                  else
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onPicked(i.value as T),
                      child: _MenuRow(i),
                    ),
              ],
            ),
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
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: _hover ? (i.danger ? c.danger : c.accent) : null,
          borderRadius: BorderRadius.circular(t.radii.s),
        ),
        child: Row(
          children: [
            if (i.icon != null) ...[Icon(i.icon, size: 18, color: fg), SizedBox(width: t.space.s)],
            Expanded(
              child: Text(
                i.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.text.muted.copyWith(color: fg, height: 1.2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
