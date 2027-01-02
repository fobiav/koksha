import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_rows.dart';
import 'middle.dart';

/// Width of the side menu.
const appSideMenuWidth = 290.0;

/// A menu sliding in from the left (the ☰ button). The rest of the window is
/// dimmed, a press on it closes the menu.
Future<T?> showAppSideMenu<T>(BuildContext context, {required WidgetBuilder builder}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: Colors.black.withValues(alpha: 0.5),
  transitionDuration: const Duration(milliseconds: 180),
  pageBuilder: (ctx, _, _) => Align(
    alignment: Alignment.centerLeft,
    child: Material(
      color: ctx.tokens.colors.surface,
      child: SizedBox(width: appSideMenuWidth, height: double.infinity, child: builder(ctx)),
    ),
  ),
  transitionBuilder: (_, animation, _, child) => SlideTransition(
    position: Tween(
      begin: const Offset(-0.3, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
    child: FadeTransition(opacity: animation, child: child),
  ),
);

/// A side menu item: icon, caption, something on the right.
class AppSideMenuItem extends StatelessWidget {
  const AppSideMenuItem({super.key, this.icon, this.leading, required this.label, required this.onTap, this.trailing});

  final IconData? icon;

  /// Instead of an icon (an account avatar).
  final Widget? leading;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: t.space.s),
      child: AppLitRow(
        onTap: onTap,
        builder: (_, _) => Container(
          height: t.sizes.row,
          padding: EdgeInsets.symmetric(horizontal: t.space.s),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: OverflowBox(
                  maxWidth: 32,
                  maxHeight: 32,
                  child: leading ?? Icon(icon, size: t.sizes.iconM, color: c.textMuted),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppLine(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.text.label.copyWith(color: c.textStrong, fontWeight: FontWeight.w500),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
