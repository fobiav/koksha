import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_long_press.dart';

/// A small plate button (reaction, label). `selected` means own/chosen.
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.label, this.selected = false, this.onTap, this.onMenu});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// A menu: right mouse button or long press, at the point of the press.
  final void Function(Offset position)? onMenu;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return AppLongPress(
      onMenu: onMenu,
      child: GestureDetector(
        onSecondaryTapUp: onMenu == null ? null : (d) => onMenu!(d.globalPosition),
        child: AppInk(
          borderRadius: BorderRadius.circular(t.radii.pill),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: t.space.s, vertical: 2),
            decoration: BoxDecoration(
              color: selected ? c.accent.withValues(alpha: 0.18) : c.surfaceRaised,
              borderRadius: BorderRadius.circular(t.radii.pill),
              border: Border.all(color: selected ? c.accent : c.border),
            ),
            child: Text(label, style: t.text.caption.copyWith(color: c.text)),
          ),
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
    final radius = BorderRadius.circular(14);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: c.accent.withValues(alpha: 0.18),
        borderRadius: radius,
        child: AppInk(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(icon, size: 16, color: c.accent),
                Text(
                  label,
                  style: t.text.muted.copyWith(color: c.accent, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
