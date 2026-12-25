import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';

/// Sizes of [AppIconButton]; the icon in it is always the same.
enum AppIconSize {
  /// Beside a text and inside other things.
  small,

  /// As tall as buttons and fields.
  row,

  /// In the message field.
  tool,
}

/// A square icon button with a tooltip.
class AppIconButton extends StatefulWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
    this.onMenu,
    this.size = AppIconSize.row,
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

  final AppIconSize size;

  /// The main icon of its place ("Send"): bright in every theme.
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
    final (size, iconSize) = switch (widget.size) {
      AppIconSize.small => (t.sizes.small, t.sizes.iconS),
      AppIconSize.row => (t.sizes.row, t.sizes.iconM),
      AppIconSize.tool => (t.sizes.tool, t.sizes.iconM),
    };
    final fg = widget.danger
        ? c.danger
        : widget.accent && enabled
        ? c.accentStrong
        : widget.active
        ? c.textStrong
        : (!enabled ? c.textFaint : (_hover ? c.text : c.textMuted));
    final radius = BorderRadius.circular(t.touch ? size / 2 : t.radii.m);
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: AppHover(
        borderRadius: radius,
        tooltip: widget.plain ? null : widget.tooltip,
        onTap: widget.onPressed,
        onMenu: widget.onMenu,
        onHover: (on) => setState(() => _hover = on),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: widget.active ? c.active : c.active.withValues(alpha: 0),
            borderRadius: radius,
          ),
          child: Icon(widget.icon, size: iconSize, color: fg),
        ),
      ),
    );
  }
}
