import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'middle.dart';

/// A 16:9 frame for the camera picture; until there is one, an explanation on a
/// dark background.
class AppMediaFrame extends StatelessWidget {
  const AppMediaFrame({super.key, required this.text, this.child});

  final String text;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(t.radii.m),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: const Color(0xFF000000),
          child:
              child ??
              Center(
                child: Padding(
                  padding: EdgeInsets.all(t.space.l),
                  child: AppLine(
                    text,
                    textAlign: TextAlign.center,
                    style: t.text.muted.copyWith(color: const Color(0xFFB9BBBE)),
                  ),
                ),
              ),
        ),
      ),
    );
  }
}

/// A place for a picture or a clip of any shape: [child] is shown whole, the
/// rest is filled with a calm background.
class AppMediaBox extends StatelessWidget {
  const AppMediaBox({super.key, required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(t.radii.m),
      child: ColoredBox(
        color: t.colors.surface,
        child: SizedBox(height: height, width: double.infinity, child: child),
      ),
    );
  }
}
