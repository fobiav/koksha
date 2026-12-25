import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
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
      elevation: 16,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.radii.l),
        side: BorderSide(color: t.colors.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.move,
            child: Container(
              height: barHeight - 2,
              padding: const EdgeInsets.only(left: 14, right: 6),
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
                  AppIconButton(icon: AppIcons.close, tooltip: l.toolCancel, onPressed: onClose),
                ],
              ),
            ),
          ),
          if (!minimized) ...[
            Expanded(
              child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: child),
            ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: t.colors.border)),
              ),
              child: footer,
            ),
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
    final radius = BorderRadius.circular(t.radii.m);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: t.colors.surface,
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppInk(
              borderRadius: radius,
              onTap: onToggle,
              onHover: (on) => on ? onHover?.call() : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Expanded(child: AppLine(title, style: t.text.bodyStrong)),
                    Icon(open ? AppIcons.collapse : AppIcons.chevronDown, size: 18, color: t.colors.textMuted),
                  ],
                ),
              ),
            ),
            if (open)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
          ],
        ),
      ),
    );
  }
}
