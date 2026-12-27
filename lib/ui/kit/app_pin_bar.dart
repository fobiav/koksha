import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'middle.dart';

/// The strip of a pinned message under the chat header: dashes on the left show
/// which of the pinned ones it is.
class AppPinBar extends StatelessWidget {
  const AppPinBar({
    super.key,
    required this.title,
    required this.text,
    required this.count,
    required this.index,
    required this.allTooltip,
    required this.onTap,
    required this.onAll,
  });

  final String title;
  final String text;
  final int count;
  final int index;
  final String allTooltip;
  final VoidCallback onTap;
  final VoidCallback onAll;

  /// No more dashes fit.
  static const _dots = 6;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final line = t.text.muted.copyWith(height: 1.25);
    // Two lines of large text need more.
    final lines = MediaQuery.textScalerOf(context).scale(line.fontSize! * line.height!).ceilToDouble() * 2;
    return AppInk(
      color: c.surface,
      onTap: onTap,
      child: Container(
        height: math.max(48, lines + 2 * t.space.xs + 1),
        padding: EdgeInsets.fromLTRB(t.space.l, t.space.xs, t.space.s, t.space.xs),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.border)),
        ),
        child: Row(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                for (var i = 0; i < count && i < _dots; i++)
                  Flexible(
                    child: Container(
                      width: 3,
                      height: count == 1 ? 32 : 12,
                      decoration: BoxDecoration(
                        color: c.accent.withValues(alpha: i == index % _dots ? 1 : 0.35),
                        borderRadius: BorderRadius.circular(t.radii.pill),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(width: t.space.s),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppLine(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: line.copyWith(color: c.accent, fontWeight: FontWeight.w600),
                  ),
                  AppLine(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: line.copyWith(color: c.text),
                  ),
                ],
              ),
            ),
            AppIconButton(icon: AppIcons.pin, tooltip: allTooltip, onPressed: onAll),
          ],
        ),
      ),
    );
  }
}
