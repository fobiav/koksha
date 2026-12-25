import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_icon.dart';
import 'middle.dart';

/// Over the place where a file is dragged: "Drop to send".
class AppDropHint extends StatelessWidget {
  const AppDropHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return IgnorePointer(
      child: Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.colors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(t.radii.l),
          border: Border.all(color: t.colors.accent, width: 2),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Icon(AppIcons.drop, size: 48, color: t.colors.accent),
              AppLine(text, style: t.text.heading, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
