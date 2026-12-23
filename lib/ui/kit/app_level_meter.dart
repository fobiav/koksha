import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Volume bar: `level` and the mark `mark` are from 0 to 1. Below the mark the
/// bar is grey, at the very maximum red.
class AppLevelMeter extends StatelessWidget {
  const AppLevelMeter({super.key, required this.level, this.mark});

  final double level;
  final double? mark;

  /// From this fraction the sound almost hits the limit.
  static const _loud = 0.96;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final value = level.clamp(0.0, 1.0);
    final color = mark != null && value < mark!
        ? c.textMuted
        : value > _loud
        ? c.danger
        : c.success;
    return SizedBox(
      height: 14,
      child: LayoutBuilder(
        builder: (_, box) => Stack(
          alignment: Alignment.centerLeft,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(t.radii.s),
              child: SizedBox(
                width: box.maxWidth,
                height: 8,
                child: Stack(
                  children: [
                    Positioned.fill(child: ColoredBox(color: c.borderStrong)),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: box.maxWidth * value,
                      child: ColoredBox(color: color),
                    ),
                  ],
                ),
              ),
            ),
            if (mark case final m?)
              Positioned(
                left: (box.maxWidth * m.clamp(0.0, 1.0) - 1).clamp(0.0, box.maxWidth - 2),
                top: 0,
                bottom: 0,
                width: 2,
                child: ColoredBox(color: c.text),
              ),
          ],
        ),
      ),
    );
  }
}
