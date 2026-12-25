import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_icon.dart';
import 'middle.dart';

/// Tone of a status message.
enum AppStatusTone { success, warning, danger, info }

/// A plate with an icon and text: "Server is compatible", "No connection" and
/// so on.
class AppStatus extends StatelessWidget {
  const AppStatus({super.key, required this.tone, required this.text});

  final AppStatusTone tone;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final (Color color, IconData icon) = switch (tone) {
      AppStatusTone.success => (c.success, AppIcons.check),
      AppStatusTone.warning => (c.warning, AppIcons.warning),
      AppStatusTone.danger => (c.danger, AppIcons.error),
      AppStatusTone.info => (c.accent, AppIcons.server),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: t.space.m, vertical: t.space.s),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(t.radii.m)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: t.sizes.iconS, color: color),
          SizedBox(width: t.space.s),
          Flexible(
            child: AppLine(text, style: t.text.body.copyWith(color: c.textStrong)),
          ),
        ],
      ),
    );
  }
}
