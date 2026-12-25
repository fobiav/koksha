import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_icon.dart';
import 'app_tooltip.dart';
import 'middle.dart';

/// Lenses of a phone camera over the video: a circle for every [stops], the one
/// that is on shows the exact zoom. [onFlip] changes the side.
class AppZoomBar extends StatelessWidget {
  const AppZoomBar({
    super.key,
    required this.zoom,
    required this.stops,
    required this.current,
    required this.onZoom,
    this.onFlip,
    this.flipTooltip = '',
  });

  final double zoom;
  final List<double> stops;
  final double? current;
  final ValueChanged<double> onZoom;
  final VoidCallback? onFlip;
  final String flipTooltip;

  static String _short(double z) => z.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    const shade = Color(0x99000000);
    const white = Color(0xFFFFFFFF);
    Widget circle({required Widget child, required VoidCallback onTap, bool on = false}) => GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      // The place for a finger is larger than the circle.
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: Container(
            width: on ? 38 : 32,
            height: on ? 38 : 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: shade, shape: BoxShape.circle),
            child: child,
          ),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (stops.length > 1)
          for (final s in stops)
            circle(
              on: s == current,
              onTap: () => onZoom(s),
              child: AppLine(
                s == current ? '${_short(zoom)}×' : _short(s),
                style: t.text.caption.copyWith(
                  color: s == current ? t.colors.warning : white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        if (onFlip case final flip?)
          AppTooltip(
            message: flipTooltip,
            child: circle(
              onTap: flip,
              child: const Icon(AppIcons.cameraFlip, size: 20, color: white),
            ),
          ),
      ],
    );
  }
}
