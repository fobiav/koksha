import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A panel with a background and rounded corners: a group of related elements.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding});

  final Widget child;

  /// Inner padding; `null` for the usual one.
  final double? padding;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: EdgeInsets.all(padding ?? t.space.l),
      decoration: BoxDecoration(
        color: t.colors.surface,
        borderRadius: BorderRadius.circular(t.radii.l),
        border: Border.all(color: t.colors.border),
      ),
      child: child,
    );
  }
}
