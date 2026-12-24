import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_status.dart';

/// A metric row: name on the left, value on the right (a bad one in red).
class AppStatRow extends StatelessWidget {
  const AppStatRow(this.label, this.value, {super.key, this.tone});

  final String label;
  final String value;

  /// `null`: the usual colour.
  final AppStatusTone? tone;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: t.text.muted)),
          const SizedBox(width: 12),
          Text(
            value,
            style: t.text.bodyStrong.copyWith(
              color: switch (tone) {
                AppStatusTone.success => c.success,
                AppStatusTone.warning => c.warning,
                AppStatusTone.danger => c.danger,
                AppStatusTone.info || null => null,
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Ping in the call header: a coloured number, a press shows details.
class AppPingChip extends StatelessWidget {
  const AppPingChip({super.key, required this.ms, required this.label, required this.tooltip, this.onTap});

  final int ms;
  final String label;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Tooltip(
      message: tooltip,
      child: AppInk(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: Text(
            label,
            style: t.text.caption.copyWith(
              color: switch (ms) {
                > 250 => c.danger,
                > 120 => c.warning,
                _ => c.success,
              },
            ),
          ),
        ),
      ),
    );
  }
}
