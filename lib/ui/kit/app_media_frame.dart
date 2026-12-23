import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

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
                  child: Text(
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
