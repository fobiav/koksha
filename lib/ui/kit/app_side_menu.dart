import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_avatar.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'middle.dart';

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
      child: SizedBox(width: 290, height: double.infinity, child: builder(ctx)),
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
class AppSideMenuItem extends StatefulWidget {
  const AppSideMenuItem({super.key, this.icon, this.leading, required this.label, required this.onTap, this.trailing});

  final IconData? icon;

  /// Instead of an icon (an account avatar).
  final Widget? leading;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  State<AppSideMenuItem> createState() => _AppSideMenuItemState();
}

class _AppSideMenuItemState extends State<AppSideMenuItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: t.sizes.tool,
          margin: EdgeInsets.symmetric(horizontal: t.space.s),
          padding: EdgeInsets.symmetric(horizontal: t.space.s),
          decoration: BoxDecoration(
            color: _hover ? c.hover : c.hover.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(t.radii.m),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: OverflowBox(
                  maxWidth: 32,
                  maxHeight: 32,
                  child: widget.leading ?? Icon(widget.icon, size: t.sizes.iconM, color: c.textMuted),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppLine(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.text.label.copyWith(color: c.textStrong, fontWeight: FontWeight.w500),
                ),
              ),
              ?widget.trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// A plate button with the status: a dot, a caption, a down arrow.
class AppStatusButton extends StatelessWidget {
  const AppStatusButton({super.key, required this.dot, required this.label, required this.onTap});

  final AppPresenceDot dot;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return AppInk(
      color: c.surfaceRaised,
      borderRadius: BorderRadius.circular(t.radii.m),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space.m),
        child: SizedBox(
          height: t.sizes.row,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: t.space.s,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: presenceColor(dot, c), shape: BoxShape.circle),
              ),
              AppLine(
                label,
                style: t.text.caption.copyWith(color: c.textStrong, fontWeight: FontWeight.w600),
              ),
              Icon(AppIcons.chevronDown, size: t.sizes.iconS, color: c.text),
            ],
          ),
        ),
      ),
    );
  }
}
