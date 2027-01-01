import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_dust.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'middle.dart';

/// A picture or video under a spoiler: dots until pressed.
class AppSpoiler extends StatefulWidget {
  const AppSpoiler({super.key, required this.hint, required this.child});

  final String hint;
  final Widget child;

  @override
  State<AppSpoiler> createState() => _AppSpoilerState();
}

class _AppSpoilerState extends State<AppSpoiler> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    if (_open) return widget.child;
    final t = context.tokens;
    return AppHover(
      borderRadius: BorderRadius.circular(t.radii.m),
      onTap: () => setState(() => _open = true),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(t.radii.m),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Takes the room of the picture, which is not drawn.
            Visibility.maintain(visible: false, child: IgnorePointer(child: widget.child)),
            Positioned.fill(
              child: ColoredBox(
                color: t.colors.surfaceRaised,
                child: AppDust(color: t.colors.text),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(t.radii.pill),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const Icon(AppIcons.spoiler, size: 16, color: Colors.white),
                    AppLine(widget.hint, style: t.text.caption.copyWith(color: Colors.white)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
