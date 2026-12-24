import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';

/// One of several ready-made choices that can be listened to before choosing.
class AppPresetTile extends StatelessWidget {
  const AppPresetTile({
    super.key,
    required this.title,
    required this.note,
    this.hint,
    required this.selected,
    required this.onTap,
    required this.playing,
    required this.playTooltip,
    required this.onPlay,
  });

  final String title;
  final String note;

  /// A short remark at the right edge ("+45 ms").
  final String? hint;
  final bool selected;
  final VoidCallback onTap;

  final bool playing;
  final String playTooltip;

  /// `null`: there is nothing to play yet.
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final radius = BorderRadius.circular(t.radii.m);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? c.accent : c.border, width: selected ? 2 : 1),
        ),
        child: AppInk(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
            child: Row(
              children: [
                AppIconButton(
                  icon: playing ? AppIcons.pause : AppIcons.play,
                  tooltip: playTooltip,
                  active: playing,
                  accent: true,
                  onPressed: onPlay,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.text.bodyStrong),
                      Text(note, style: t.text.caption),
                    ],
                  ),
                ),
                if (hint case final hint?) ...[const SizedBox(width: 8), Text(hint, style: t.text.caption)],
                const SizedBox(width: 8),
                Icon(AppIcons.sent, size: 18, color: selected ? c.accent : const Color(0x00000000)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
