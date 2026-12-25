import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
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
      padding: alert ? const EdgeInsets.fromLTRB(16, 10, 16, 0) : const EdgeInsets.fromLTRB(16, 16, 16, 0),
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
  Widget build(BuildContext context) => SizedBox(
    height: 32,
    child: Row(
      children: [
        const SizedBox(width: 8),
        Expanded(
          child: AppLine(
            capitals(context, label),
            style: context.tokens.text.section,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ?trailing,
      ],
    ),
  );
}
