import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_rows.dart';

/// What the content lies on. Layers differ by colour and have no lines around them, so a card on a
/// panel of its own colour takes the colour under the panel.
class AppLayer extends InheritedWidget {
  const AppLayer({super.key, required this.color, required super.child});

  final Color color;

  static Color cardOn(BuildContext context) {
    final c = context.tokens.colors;
    final under = context.dependOnInheritedWidgetOfExactType<AppLayer>()?.color ?? c.background;
    return under == c.surface ? c.background : c.surface;
  }

  @override
  bool updateShouldNotify(AppLayer old) => old.color != color;
}

/// A panel with a background and rounded corners: a group of related elements.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding});

  final Widget child;

  /// Inner padding; `null` for the usual one.
  final double? padding;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = AppLayer.cardOn(context);
    return Container(
      padding: EdgeInsets.all(padding ?? t.space.m),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(t.radii.l)),
      child: AppLayer(
        color: color,
        child: AppRows.inside(context, padding: padding ?? t.space.m, child: child),
      ),
    );
  }
}
