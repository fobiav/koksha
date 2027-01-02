import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'middle.dart';

/// What to do one after another, with numbers.
class AppSteps extends StatelessWidget {
  const AppSteps(this.steps, {super.key});

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: t.space.m,
      children: [
        for (final (i, step) in steps.indexed)
          Row(
            spacing: t.space.m,
            children: [
              SizedBox.square(
                dimension: t.sizes.iconM,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: t.colors.accent.withValues(alpha: 0.22), shape: BoxShape.circle),
                  child: Center(
                    child: AppLine('${i + 1}', style: t.text.caption.copyWith(color: t.colors.textStrong)),
                  ),
                ),
              ),
              Expanded(child: AppLine(step, style: t.text.body)),
            ],
          ),
      ],
    );
  }
}
