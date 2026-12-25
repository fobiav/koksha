import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'capitals.dart';
import 'middle.dart';

/// Kind of text. Matches the styles in [AppTypography].
enum AppTextStyle { display, title, heading, body, bodyStrong, muted, caption, section }

/// Text in one of the theme styles.
class AppText extends StatelessWidget {
  const AppText(this.text, {super.key, this.style = AppTextStyle.body, this.maxLines, this.align});

  const AppText.display(this.text, {super.key, this.maxLines, this.align}) : style = AppTextStyle.display;
  const AppText.title(this.text, {super.key, this.maxLines, this.align}) : style = AppTextStyle.title;
  const AppText.heading(this.text, {super.key, this.maxLines, this.align}) : style = AppTextStyle.heading;
  const AppText.muted(this.text, {super.key, this.maxLines, this.align}) : style = AppTextStyle.muted;
  const AppText.caption(this.text, {super.key, this.maxLines, this.align}) : style = AppTextStyle.caption;

  /// A group caption in capitals ("STATUS").
  const AppText.section(this.text, {super.key, this.maxLines, this.align}) : style = AppTextStyle.section;

  final String text;
  final AppTextStyle style;
  final int? maxLines;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens.text;
    final s = switch (style) {
      AppTextStyle.display => t.display,
      AppTextStyle.title => t.title,
      AppTextStyle.heading => t.heading,
      AppTextStyle.body => t.body,
      AppTextStyle.bodyStrong => t.bodyStrong,
      AppTextStyle.muted => t.muted,
      AppTextStyle.caption => t.caption,
      AppTextStyle.section => t.section,
    };
    return AppLine(
      style == AppTextStyle.section ? capitals(context, text) : text,
      style: s,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: align,
    );
  }
}
