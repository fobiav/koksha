import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';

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
    return Material(
      color: c.surface,
      child: AppInk(
        onTap: onTap,
        child: Container(
          height: 50,
          padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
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
                        height: count == 1 ? 34 : 12,
                        decoration: BoxDecoration(
                          color: c.accent.withValues(alpha: i == index % _dots ? 1 : 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.text.muted.copyWith(color: c.accent, fontWeight: FontWeight.w600, height: 1.25),
                    ),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.text.muted.copyWith(color: c.text, height: 1.25),
                    ),
                  ],
                ),
              ),
              AppIconButton(icon: AppIcons.pin, tooltip: allTooltip, onPressed: onAll),
            ],
          ),
        ),
      ),
    );
  }
}
