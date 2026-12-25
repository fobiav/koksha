import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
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
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 6),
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
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: body,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
