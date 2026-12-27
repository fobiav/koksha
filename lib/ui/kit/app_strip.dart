import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// The side panel folded to a strip of avatars. What lies in it asks [of] and
/// draws itself without names: rows, tabs, panels at the bottom.
class AppStrip extends InheritedWidget {
  const AppStrip({super.key, required this.on, required super.child});

  final bool on;

  /// Two buttons beside each other and the gaps around them.
  static double widthOf(AppTokens t) => 2 * t.sizes.row + 3 * t.space.xs;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppStrip>()?.on ?? false;

  @override
  bool updateShouldNotify(AppStrip old) => old.on != on;
}

/// Buttons in the strip: two in a line, a single one in the middle.
class AppStripButtons extends StatelessWidget {
  const AppStripButtons({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      heightFactor: 1,
      child: SizedBox(
        width: 2 * t.sizes.row + t.space.xs,
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: t.space.xs,
          runSpacing: t.space.xs,
          children: children,
        ),
      ),
    );
  }
}
