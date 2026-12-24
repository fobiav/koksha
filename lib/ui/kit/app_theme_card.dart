import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';

/// A theme card: a miniature chat in its colours and the title.
class AppThemeCard extends StatelessWidget {
  const AppThemeCard({
    super.key,
    required this.label,
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final String label;

  /// Colours of the theme shown by the card.
  final AppColors colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(t.radii.m + 2);
    Widget bubble(Color color, Alignment at) => Align(
      alignment: at,
      child: FractionallySizedBox(
        widthFactor: 0.6,
        child: Container(
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? c.accent : c.accent.withValues(alpha: 0), width: 2),
        ),
        child: AppInk(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 54,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: colors.chatBackground, borderRadius: BorderRadius.circular(6)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 5,
                    children: [
                      bubble(colors.bubbleTheirs, Alignment.centerLeft),
                      bubble(colors.bubbleMine, Alignment.centerRight),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(label, style: t.text.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
