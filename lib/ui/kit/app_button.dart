import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Kind of button. There are no others: a special button means a new option
/// here.
enum AppButtonVariant {
  /// The main action of the screen (one per screen).
  primary,

  /// An ordinary action.
  secondary,

  /// Join, accept: green.
  success,

  /// A dangerous action (delete, leave).
  danger,

  /// Without background: secondary actions in rows and panels.
  ghost,
}

/// A button with text and an optional icon.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.secondary,
    this.icon,
    this.busy = false,
    this.expand = false,
  });

  final String label;

  /// `null`: the button is inactive.
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;

  /// An action is running: an indicator is shown, presses are ignored.
  final bool busy;

  /// Stretch to the full width.
  final bool expand;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final enabled = widget.onPressed != null && !widget.busy;

    final (Color bg, Color bgHover, Color fg) = switch (widget.variant) {
      AppButtonVariant.primary => (c.accent, c.accentHover, c.onAccent),
      AppButtonVariant.secondary => (c.surfaceRaised, c.active, c.text),
      AppButtonVariant.success => (c.success, Color.lerp(c.success, c.background, 0.15)!, c.onAccent),
      AppButtonVariant.danger => (c.danger, Color.lerp(c.danger, c.background, 0.15)!, c.onAccent),
      AppButtonVariant.ghost => (c.surfaceRaised.withValues(alpha: 0), c.hover, c.text),
    };

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.busy)
          SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        else if (widget.icon != null)
          Icon(widget.icon, size: 16, color: fg),
        if (widget.busy || widget.icon != null) SizedBox(width: t.space.s),
        Flexible(
          child: Text(
            widget.label,
            style: t.text.label.copyWith(color: fg),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      enabled: enabled,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: enabled ? widget.onPressed : null,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 120),
            opacity: enabled || widget.busy ? 1 : 0.5,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              padding: EdgeInsets.symmetric(horizontal: t.space.l, vertical: t.space.s + 2),
              decoration: BoxDecoration(
                color: _hover && enabled ? bgHover : bg,
                borderRadius: BorderRadius.circular(t.radii.s),
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
