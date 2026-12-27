import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'middle.dart';

/// A settings row: title, explanation and a control on the right.
class AppSettingRow extends StatelessWidget {
  const AppSettingRow({super.key, required this.title, this.description, required this.control, this.small = false});

  final String title;
  final String? description;
  final Widget control;

  /// The description as small as under a checkbox: for a row between them.
  final bool small;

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
                  SizedBox(height: t.space.xxs),
                  AppLine(description!, style: small ? t.text.caption : t.text.muted),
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
