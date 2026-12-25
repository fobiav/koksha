import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_long_press.dart';

/// A square icon button with a tooltip.
class AppIconButton extends StatefulWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
    this.onMenu,
    this.size = 32,
    this.iconSize = 20,
    this.accent = false,
    this.danger = false,
    this.plain = false,
  });

  final IconData icon;

  /// The tooltip is required: a button without text needs an explanation.
  final String tooltip;

  /// The icon says it all (an arrow to the next picture): the text is only for
  /// screen readers.
  final bool plain;
  final VoidCallback? onPressed;

  /// Selected (for example, the current section in the side panel).
  final bool active;

  final double size;
  final double iconSize;

  /// Icon in the accent colour ("Send").
  final bool accent;

  /// Off, and it matters (microphone, sound): a red icon.
  final bool danger;

  /// Extra menu: right mouse button or long press, at the point of the press.
  final void Function(Offset position)? onMenu;

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final enabled = widget.onPressed != null;
    // A finger needs more room; small marks next to text grow a little.
    final size = !t.touch
        ? widget.size
        : widget.size < 32
        ? widget.size + 8
        : t.tapHeight(widget.size, 44);
    final iconSize = t.touch ? widget.iconSize * 1.15 : widget.iconSize;
    final bg = widget.active ? c.active : (_hover && enabled ? c.hover : c.hover.withValues(alpha: 0));
    final fg = widget.danger
        ? c.danger
        : widget.accent && enabled
        ? c.accent
        : widget.active
        ? c.textStrong
        : (!enabled ? c.textFaint : (_hover ? c.text : c.textMuted));

    final button = Semantics(
      button: true,
      label: widget.tooltip,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AppLongPress(
          onMenu: widget.onMenu,
          child: GestureDetector(
            onTap: widget.onPressed,
            onSecondaryTapUp: widget.onMenu == null ? null : (d) => widget.onMenu!(d.globalPosition),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: size,
              height: size,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(t.touch ? size : t.radii.s)),
              child: Icon(widget.icon, size: iconSize, color: fg),
            ),
          ),
        ),
      ),
    );
    return widget.plain ? button : Tooltip(message: widget.tooltip, child: button);
  }
}
