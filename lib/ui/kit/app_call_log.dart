import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';

/// A finished call in the chat: a handset, how it ended, its duration and "Call
/// again" on a press.
class AppCallLog extends StatelessWidget {
  const AppCallLog({
    super.key,
    required this.title,
    required this.note,
    required this.missed,
    this.again,
    this.onAgain,
  });

  final String title;
  final String note;

  /// Nobody answered: the handset is red.
  final bool missed;
  final String? again;
  final VoidCallback? onAgain;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Tooltip(
          message: again ?? '',
          child: Material(
            color: missed ? c.danger : c.success,
            shape: const CircleBorder(),
            child: AppInk(
              circle: true,
              onTap: onAgain,
              child: SizedBox.square(
                dimension: 38,
                child: Icon(missed ? AppIcons.callEnd : AppIcons.call, size: 18, color: c.onAccent),
              ),
            ),
          ),
        ),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: DefaultTextStyle.of(context).style.copyWith(fontWeight: FontWeight.w600)),
              Text(note, style: t.text.caption),
              if (onAgain != null)
                AppHover(
                  borderRadius: BorderRadius.circular(t.radii.s),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  child: GestureDetector(
                    onTap: onAgain,
                    child: Text(again ?? '', style: t.text.caption.copyWith(color: c.link)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
