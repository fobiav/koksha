import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Loading indicator.
class AppSpinner extends StatelessWidget {
  const AppSpinner({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CircularProgressIndicator(strokeWidth: 2, color: context.tokens.colors.accent),
  );
}
