import 'package:material_ui/material_ui.dart';

import 'middle.dart';

/// Large emoji in a row (encryption code).
class AppEmojiRow extends StatelessWidget {
  const AppEmojiRow(this.emoji, {super.key, this.size = 36});

  final List<String> emoji;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: size / 4,
    children: [for (final e in emoji) AppLine.emoji(e, style: TextStyle(fontSize: size))],
  );
}
