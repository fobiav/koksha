import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A thin divider line (vertical with `vertical: true`).
class AppDivider extends StatelessWidget {
  const AppDivider({super.key, this.vertical = false});

  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors.border;
    return vertical ? VerticalDivider(width: 1, thickness: 1, color: c) : Divider(height: 1, thickness: 1, color: c);
  }
}
