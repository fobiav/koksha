import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_rows.dart';
import 'app_window_panel.dart';
import 'middle.dart';

/// Screen skeleton: title, actions on the right and scrollable content. Inside
/// [AppWindowPanel] there is also a cross on the right.
class AppScaffold extends StatelessWidget {
  const AppScaffold({super.key, required this.title, this.actions = const [], required this.body, this.maxWidth = 720});

  final String title;
  final List<Widget> actions;
  final Widget body;

  /// Limits the content width in wide windows.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final close = AppWindowPanel.closerOf(context);
    return ColoredBox(
      color: t.colors.background,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: t.sizes.header,
            padding: EdgeInsets.only(left: t.space.xl, right: t.space.s),
            child: Row(
              children: [
                Expanded(
                  child: AppLine(title, style: t.text.title, overflow: TextOverflow.ellipsis),
                ),
                ...actions,
                if (close != null)
                  AppIconButton(icon: AppIcons.close, tooltip: L10n.of(context).close, onPressed: close),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(t.space.xl, t.space.s, t.space.xl, t.space.xl),
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: AppRows.inside(context, padding: t.space.xl, child: body),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
