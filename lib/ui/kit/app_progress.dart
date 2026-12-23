import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Progress bar: `value` from 0 to 1, `null` if the progress is unknown.
class AppProgress extends StatelessWidget {
  const AppProgress({super.key, this.value}) : usage = false;

  /// Used space: yellow from 80 %, red from 95 %.
  const AppProgress.usage(double this.value, {super.key}) : usage = true;

  final double? value;
  final bool usage;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(t.radii.s),
      child: LinearProgressIndicator(
        value: value,
        minHeight: usage ? 8 : 4,
        color: usage
            ? (value! >= 0.95 ? t.colors.danger : (value! >= 0.8 ? t.colors.warning : t.colors.accent))
            : t.colors.success,
        backgroundColor: t.colors.borderStrong,
      ),
    );
  }
}
