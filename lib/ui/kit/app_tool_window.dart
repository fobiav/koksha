import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_card.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_rows.dart';
import 'middle.dart';

/// A tool window above the screen (theme editor): does not dim or cover the
/// rest. Moved by the [AppFloating] it lies in.
class AppToolWindow extends StatelessWidget {
  const AppToolWindow({
    super.key,
    required this.title,
    required this.minimized,
    required this.onMinimize,
    required this.onClose,
    required this.footer,
    required this.child,
  });

  /// Height when collapsed: only the title.
  static const barHeight = 44.0;

  final String title;
  final bool minimized;
  final VoidCallback onMinimize;
  final VoidCallback onClose;
  final Widget footer;

  /// Content; scrollable.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l = L10n.of(context);
    return Material(
      color: t.colors.window,
      elevation: t.lift,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(t.radii.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.move,
            child: Container(
              height: barHeight,
              padding: EdgeInsets.only(left: t.space.m, right: t.space.xs),
              color: t.colors.surface,
              child: Row(
                children: [
                  Expanded(
                    child: AppLine(title, style: t.text.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  AppIconButton(
                    icon: minimized ? AppIcons.collapse : AppIcons.chevronDown,
                    tooltip: minimized ? l.toolExpand : l.toolCollapse,
                    onPressed: onMinimize,
                  ),
                  SizedBox(width: t.space.xs),
                  AppIconButton(icon: AppIcons.close, tooltip: l.toolCancel, onPressed: onClose),
                ],
              ),
            ),
          ),
          if (!minimized) ...[
            Expanded(
              child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: child),
            ),
            Container(padding: EdgeInsets.all(t.space.m), color: t.colors.surface, child: footer),
          ],
        ],
      ),
    );
  }
}

/// A section unfolded by pressing its title.
class AppFold extends StatelessWidget {
  const AppFold({
    super.key,
    required this.title,
    required this.open,
    required this.onToggle,
    this.onHover,
    required this.children,
  });

  final String title;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback? onHover;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = AppLayer.cardOn(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: t.space.m / 2),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(t.radii.l),
        child: AppLayer(
          color: color,
          child: Padding(
            padding: EdgeInsets.all(t.space.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppInk(
                  borderRadius: BorderRadius.circular(t.radii.inside(t.radii.l, t.space.xs)),
                  onTap: onToggle,
                  onHover: (on) => on ? onHover?.call() : null,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: t.space.s),
                    child: SizedBox(
                      height: t.sizes.row,
                      child: Row(
                        children: [
                          Expanded(child: AppLine(title, style: t.text.bodyStrong)),
                          Icon(
                            open ? AppIcons.collapse : AppIcons.chevronDown,
                            size: t.sizes.iconS,
                            color: t.colors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (open)
                  Padding(
                    padding: EdgeInsets.all(t.space.s),
                    child: AppRows.inside(
                      context,
                      padding: t.space.m,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
