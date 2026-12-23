import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Gap size from the tokens.
enum GapSize { xs, s, m, l, xl, xxl }

/// Empty space between elements (the same vertically and horizontally).
class AppGap extends StatelessWidget {
  const AppGap(this.size, {super.key});

  const AppGap.xs({super.key}) : size = GapSize.xs;
  const AppGap.s({super.key}) : size = GapSize.s;
  const AppGap.m({super.key}) : size = GapSize.m;
  const AppGap.l({super.key}) : size = GapSize.l;
  const AppGap.xl({super.key}) : size = GapSize.xl;

  final GapSize size;

  /// The gap in pixels, for `EdgeInsets` inside components.
  static double of(BuildContext context, GapSize size) {
    final s = context.tokens.space;
    return switch (size) {
      GapSize.xs => s.xs,
      GapSize.s => s.s,
      GapSize.m => s.m,
      GapSize.l => s.l,
      GapSize.xl => s.xl,
      GapSize.xxl => s.xxl,
    };
  }

  @override
  Widget build(BuildContext context) {
    final v = of(context, size);
    return SizedBox(width: v, height: v);
  }
}
