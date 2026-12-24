import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';

/// Something small (text, an avatar) that acts on a press; what it does, the
/// tooltip says.
class AppPressable extends StatelessWidget {
  const AppPressable({super.key, required this.child, required this.tooltip, required this.onPressed});

  final Widget child;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      child: AppHover(
        enabled: onPressed != null,
        borderRadius: BorderRadius.circular(context.tokens.radii.s),
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onPressed, child: child),
      ),
    ),
  );
}
