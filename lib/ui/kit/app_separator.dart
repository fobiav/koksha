import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_rows.dart';
import 'app_strip.dart';
import 'capitals.dart';
import 'middle.dart';

/// A caption in the middle of a row with lines on both sides: a day in the
/// chat, "New messages" (`alert`: red).
class AppSeparator extends StatelessWidget {
  const AppSeparator(this.label, {super.key, this.alert = false});

  final String label;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final line = Expanded(child: Container(height: 1, color: alert ? c.danger.withValues(alpha: 0.55) : c.border));
    return Padding(
      padding: EdgeInsets.fromLTRB(t.space.l, alert ? t.space.m : t.space.l, t.space.l, 0),
      child: Row(
        spacing: 8,
        children: [
          line,
          AppLine(
            label,
            style: t.text.caption.copyWith(
              color: alert ? c.danger : c.textMuted,
              fontWeight: alert ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          line,
        ],
      ),
    );
  }
}

/// A list section title in capitals ("TEXT CHANNELS") with a button on the
/// right.
class AppListSection extends StatelessWidget {
  const AppListSection(this.label, {super.key, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    if (AppStrip.of(context)) {
      // No room for the words: a line between the parts of the list.
      final t = context.tokens;
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space.l, vertical: t.space.s),
        child: SizedBox(height: 2, child: ColoredBox(color: t.colors.border)),
      );
    }
    final rows = AppRows.of(context);
    return SizedBox(
      height: context.tokens.sizes.row,
      child: Row(
        children: [
          // In line with the text of the rows below.
          SizedBox(width: rows.pad - rows.hang),
          Expanded(
            child: AppLine(
              capitals(context, label),
              style: context.tokens.text.section,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?trailing,
          // In line with the ends of the rows below.
          if (trailing != null) SizedBox(width: context.tokens.space.xs),
        ],
      ),
    );
  }
}
