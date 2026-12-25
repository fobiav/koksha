import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_long_press.dart';
import 'middle.dart';

/// A list row: an icon on the left, title, caption, something on the right. The
/// right mouse button and a long press call [onMenu] with the point of the
/// press.
class AppListTile extends StatefulWidget {
  const AppListTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.onMenu,
    this.dense = false,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;
  final void Function(Offset position)? onMenu;
  final bool dense;

  @override
  State<AppListTile> createState() => _AppListTileState();
}

class _AppListTileState extends State<AppListTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final bg = widget.selected ? c.active : (_hover && widget.onTap != null ? c.hover : c.hover.withValues(alpha: 0));
    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AppLongPress(
        onMenu: widget.onMenu,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onSecondaryTapUp: widget.onMenu == null ? null : (d) => widget.onMenu!(d.globalPosition),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: t.space.m, vertical: widget.dense ? t.space.xs + 2 : t.space.s),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(t.radii.m)),
            child: Row(
              children: [
                if (widget.leading != null) ...[widget.leading!, SizedBox(width: t.space.m)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppLine(widget.title, style: t.text.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (widget.subtitle != null)
                        AppLine(widget.subtitle!, style: t.text.muted, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                if (widget.trailing != null) ...[SizedBox(width: t.space.s), widget.trailing!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
