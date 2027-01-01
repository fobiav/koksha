import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_back.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_rows.dart';
import 'app_window_panel.dart';
import 'middle.dart';

/// A window with a list on the left and what is chosen in it on the right. A narrow window shows the
/// list, then the chosen with a back arrow.
class AppSplitPanel extends StatelessWidget {
  const AppSplitPanel({
    super.key,
    required this.title,
    this.actions = const [],
    required this.list,
    required this.chosen,
    required this.onBack,
  });

  final String title;

  /// At the right of the title, while the list is visible.
  final List<Widget> actions;
  final Widget list;

  /// `null`: nothing is chosen.
  final Widget? chosen;

  /// Back to the list in a narrow window.
  final VoidCallback onBack;

  static const _narrow = 700.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final l = L10n.of(context);
    final close = AppWindowPanel.closerOf(context);
    final pad = t.touch ? t.space.l : t.space.xl;
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < _narrow;
        final inside = narrow && chosen != null;
        final body = Padding(
          padding: EdgeInsets.all(pad),
          child: AppRows.inside(context, padding: pad, child: chosen ?? const SizedBox.shrink()),
        );
        return ColoredBox(
          color: c.window,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: t.sizes.header,
                padding: EdgeInsets.only(left: t.space.l, right: t.space.s),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.border)),
                ),
                child: Row(
                  spacing: t.space.s,
                  children: [
                    if (inside) AppBackButton(tooltip: l.authBack, onPressed: onBack),
                    Expanded(
                      child: AppLine(title, style: t.text.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    if (!inside) ...actions,
                    if (close != null) AppIconButton(icon: AppIcons.close, tooltip: l.close, onPressed: close),
                  ],
                ),
              ),
              Expanded(
                child: inside
                    ? body
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (narrow)
                            Expanded(
                              child: ColoredBox(color: c.surface, child: list),
                            )
                          else ...[
                            SizedBox(
                              width: 360,
                              child: ColoredBox(color: c.surface, child: list),
                            ),
                            VerticalDivider(width: 1, thickness: 1, color: c.border),
                            Expanded(child: body),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
