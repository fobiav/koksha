import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_tooltip.dart';

/// Connection quality as bars, like on a phone: [level] from 0 (no connection)
/// to 3.
class AppQualityBars extends StatelessWidget {
  const AppQualityBars({super.key, required this.level, this.tooltip, this.idle, this.size = 12});

  final int level;
  final String? tooltip;

  /// Colour of empty bars (a dark stage has its own).
  final Color? idle;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final on = switch (level) {
      >= 3 => c.success,
      2 => c.warning,
      _ => c.danger,
    };
    final bars = SizedBox.square(
      dimension: size,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 1; i <= 3; i++)
            Container(
              width: size / 4,
              height: size * i / 3,
              decoration: BoxDecoration(
                color: i <= level || (level == 0 && i == 1) ? on : idle ?? c.borderStrong,
                // scale: bars of 4 points
                borderRadius: BorderRadius.circular(1),
              ),
            ),
        ],
      ),
    );
    return tooltip == null ? bars : AppTooltip(message: tooltip, child: bars);
  }
}
