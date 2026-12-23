import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A context menu item.
class AppMenuItem<T> {
  const AppMenuItem(T this.value, this.label, {this.icon, this.danger = false}) : divider = false;

  /// A line between groups of items.
  const AppMenuItem.divider() : value = null, label = '', icon = null, danger = false, divider = true;

  final T? value;
  final String label;
  final IconData? icon;
  final bool danger;
  final bool divider;
}

/// A context menu at [position]. Returns the chosen value. The item under the
/// mouse is filled with the accent (a dangerous one with red).
Future<T?> showAppMenu<T>(BuildContext context, Offset position, List<AppMenuItem<T>> items, {Widget? header}) {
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
    constraints: const BoxConstraints(minWidth: 200, maxWidth: 320),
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
