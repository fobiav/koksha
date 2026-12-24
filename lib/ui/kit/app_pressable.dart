import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';

/// Something small (text, an avatar) that acts on a press.
class AppPressable extends StatelessWidget {
  const AppPressable({
    super.key,
    required this.child,
    this.tooltip,
    required this.onPressed,
    this.label,
    this.circle = false,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;

  /// What a press does; `null` when it is clear without words.
  final String? tooltip;

  /// The same for a screen reader, when there is no [tooltip].
  final String? label;

  /// A round light (an avatar).
  final bool circle;

  /// How far the light goes beyond [child]; takes no space.
  final EdgeInsets padding;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final body = Semantics(
      button: true,
      label: label,
      child: AppHover(
        enabled: onPressed != null,
        circle: circle,
        padding: padding,
        borderRadius: circle ? null : BorderRadius.circular(context.tokens.radii.s),
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onPressed, child: child),
      ),
    );
    return tooltip == null ? body : Tooltip(message: tooltip, child: body);
  }
}
