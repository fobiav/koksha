import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'middle.dart';

/// A window above the screen: a title with a cross, content, buttons on their
/// own strip at the bottom. Without `title`, only the content (the question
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
        backgroundColor: t.colors.window,
        clipBehavior: Clip.antiAlias,
        elevation: 24,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radii.l)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 6),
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
                  padding: EdgeInsets.fromLTRB(20, title == null ? 24 : 8, 20, actions == null ? 20 : 14),
                  child: content(ctx),
                ),
              ),
              if (actions != null)
                Container(
                  color: t.colors.surface,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: t.space.s,
                    runSpacing: t.space.s,
                    children: actions(ctx),
                  ),
                ),
            ],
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
