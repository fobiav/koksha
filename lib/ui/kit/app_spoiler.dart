import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';

/// A picture or video under a spoiler: heavily blurred until pressed.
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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _open = true),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(t.radii.m),
          child: Stack(
            alignment: Alignment.center,
            children: [
              IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28, tileMode: TileMode.mirror),
                  child: widget.child,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(t.radii.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      const Icon(AppIcons.spoiler, size: 16, color: Colors.white),
                      Text(widget.hint, style: t.text.caption.copyWith(color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
