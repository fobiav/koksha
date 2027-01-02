import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_avatar.dart';
import 'app_hover.dart';
import 'middle.dart';

/// A small plate button (reaction, label). `selected` means own/chosen.
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.label, this.dot, this.count, this.selected = false, this.onTap, this.onMenu});

  final String label;

  /// Before the label: the colour of a state.
  final Color? dot;

  /// After it, quieter: how many there are.
  final int? count;
  final bool selected;
  final VoidCallback? onTap;

  /// A menu: right mouse button or long press, at the point of the press.
  final void Function(Offset position)? onMenu;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return AppInk(
      onMenu: onMenu,
      borderRadius: BorderRadius.circular(t.radii.pill),
      onTap: onTap,
      child: Container(
        height: t.sizes.small,
        padding: EdgeInsets.symmetric(horizontal: t.space.m),
        decoration: BoxDecoration(
          color: selected ? c.accent : c.surfaceRaised,
          borderRadius: BorderRadius.circular(t.radii.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: t.space.s,
          children: [
            if (dot case final dot?) AppDot(dot, size: 8),
            AppLine(label, style: t.text.caption.copyWith(color: selected ? c.onAccent : c.text)),
            if (count case final n?)
              AppLine('$n', style: t.text.caption.copyWith(color: selected ? c.onAccent : c.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// A label button in the accent colour: a mode turned off by a press.
class AppModeChip extends StatelessWidget {
  const AppModeChip({super.key, required this.icon, required this.label, required this.tooltip, required this.onTap});

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(t.radii.pill);
    return AppInk(
      color: c.accent.withValues(alpha: 0.18),
      borderRadius: radius,
      tooltip: tooltip,
      onTap: onTap,
      child: Container(
        height: t.sizes.small,
        padding: EdgeInsets.symmetric(horizontal: t.space.m),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: t.space.s,
          children: [
            Icon(icon, size: t.sizes.iconS, color: c.accent),
            AppLine(
              label,
              style: t.text.muted.copyWith(color: c.accent, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
