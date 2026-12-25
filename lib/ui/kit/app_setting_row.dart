import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'middle.dart';

/// A settings row: title, explanation and a control on the right.
class AppSettingRow extends StatelessWidget {
  const AppSettingRow({super.key, required this.title, this.description, required this.control});

  final String title;
  final String? description;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: t.space.s),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppLine(title, style: t.text.bodyStrong),
                if (description != null) ...[
                  SizedBox(height: t.space.xs / 2),
                  AppLine(description!, style: t.text.muted),
                ],
              ],
            ),
          ),
          SizedBox(width: t.space.l),
          control,
        ],
      ),
    );
  }
}
