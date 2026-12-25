import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// The hint of the app: below what it is about, never over it; above, when there is no room below.
/// A button takes its hint itself (`tooltip`), this one is for what cannot be pressed.
class AppTooltip extends StatelessWidget {
  const AppTooltip({super.key, required this.message, required this.child, this.byMouse = false});

  /// `null` or empty: no hint.
  final String? message;

  /// Only under the mouse, not after a long press.
  final bool byMouse;
  final Widget child;

  static const _gap = 4.0;

  static Offset _place(TooltipPositionContext p) {
    final below = p.target.dy + p.targetSize.height / 2 + _gap;
    final above = p.target.dy - p.targetSize.height / 2 - _gap - p.tooltipSize.height;
    final y = below + p.tooltipSize.height <= p.overlaySize.height - 4 || above < 4 ? below : above;
    final x = p.target.dx - p.tooltipSize.width / 2;
    return Offset(x.clamp(4, max(4, p.overlaySize.width - p.tooltipSize.width - 4)), y);
  }

  @override
  Widget build(BuildContext context) => message == null
      ? child
      : Tooltip(
          message: message,
          positionDelegate: _place,
          triggerMode: byMouse ? TooltipTriggerMode.manual : null,
          child: child,
        );
}
