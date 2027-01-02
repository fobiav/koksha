import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_divider.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_rows.dart';
import 'middle.dart';

/// A window above the screen: a title with a cross, content, buttons on their
/// own strip at the bottom. The cross closes it, so there is no button that only closes. Without `title`, only the content (the question
/// before a call). `owned`: field controllers of the window, released once it
/// is completely closed (after the animation), not right after `pop`.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  String? title,
  required Widget Function(BuildContext context) content,
  List<Widget> Function(BuildContext context)? actions,
  double width = 460,
  List<ChangeNotifier> owned = const [],
}) {
  return showDialog<T>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.73),
    builder: (ctx) {
      final t = ctx.tokens;
      final dialog = Dialog(
        backgroundColor: t.colors.surface,
        insetPadding: EdgeInsets.symmetric(horizontal: t.touch ? t.space.l : t.space.xl, vertical: t.space.xl),
        clipBehavior: Clip.antiAlias,
        elevation: t.lift,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radii.l)),
        child: AppLayer(
          color: t.colors.surface,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width, maxHeight: 640),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(t.space.l, t.space.s, t.space.s, 0),
                    child: Row(
                      children: [
                        Expanded(child: AppLine(title, style: t.text.title)),
                        AppIconButton(
                          icon: AppIcons.close,
                          tooltip: L10n.of(ctx).close,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      t.space.l,
                      title == null ? t.space.l : t.space.s,
                      t.space.l,
                      t.space.l,
                    ),
                    child: AppRows.inside(ctx, padding: t.space.l, child: content(ctx)),
                  ),
                ),
                if (actions != null) ...[
                  // The content goes under the line, not into the buttons.
                  const AppDivider(),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: t.space.l, vertical: t.space.m),
                    child: AppButtons(end: true, fill: t.touch, children: actions(ctx)),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
      return owned.isEmpty ? dialog : _Owner(owned: owned, child: dialog);
    },
  );
}

class _Owner extends StatefulWidget {
  const _Owner({required this.owned, required this.child});

  final List<ChangeNotifier> owned;
  final Widget child;

  @override
  State<_Owner> createState() => _OwnerState();
}

class _OwnerState extends State<_Owner> {
  @override
  void dispose() {
    for (final c in widget.owned) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
