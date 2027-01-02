import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_rows.dart';
import 'middle.dart';

/// A list row: an icon on the left, title, caption, something on the right. The
/// right mouse button and a long press call [onMenu] with the point of the
/// press.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    this.leading,
    required this.title,
    this.beside,
    this.subtitle,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.onMenu,
    this.dense = false,
    this.online = false,
  });

  final Widget? leading;
  final String title;

  /// At the end of the line of the title: a state, a date.
  final Widget? beside;
  final String? subtitle;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;
  final void Function(Offset position)? onMenu;
  final bool dense;

  /// The caption in the colour of "online".
  final bool online;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = AppLine(title, style: t.text.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis);
    return AppRowHang(
      child: AppLitRow(
        selected: selected,
        onTap: onTap,
        onMenu: onMenu,
        builder: (context, _) => Container(
          constraints: BoxConstraints(minHeight: t.sizes.row),
          padding: EdgeInsets.symmetric(horizontal: AppRows.of(context).pad, vertical: dense ? t.space.xs : t.space.s),
          child: Row(
            children: [
              if (leading != null) ...[leading!, SizedBox(width: t.space.m)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (beside case final beside?)
                      LayoutBuilder(
                        builder: (_, box) => Row(
                          spacing: t.space.s,
                          children: [
                            Expanded(child: name),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.75),
                              child: beside,
                            ),
                          ],
                        ),
                      )
                    else
                      name,
                    if (subtitle != null)
                      AppLine(
                        subtitle!,
                        style: online ? t.text.muted.copyWith(color: t.colors.online) : t.text.muted,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[SizedBox(width: t.space.s), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}
