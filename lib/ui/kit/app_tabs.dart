import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_badge.dart';
import 'app_hover.dart';
import 'middle.dart';

/// A tab for [AppTabs]; `count` is the unread number.
class AppTab<T> {
  const AppTab(this.value, this.label, {this.count = 0});

  final T value;
  final String label;
  final int count;
}

/// Tabs with a line under the chosen one ("Chats / Servers" above the list).
class AppTabs<T> extends StatelessWidget {
  const AppTabs({super.key, required this.tabs, required this.value, required this.onChanged});

  final List<AppTab<T>> tabs;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Container(
      height: t.sizes.row + 2 * t.space.xs,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final tab in tabs)
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // The light touches neither the line nor the other tab.
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: t.space.s, vertical: t.space.xs),
                    child: AppHover(
                      borderRadius: BorderRadius.circular(t.radii.m),
                      onTap: () => onChanged(tab.value),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppLine(
                            tab.label,
                            style: t.text.label.copyWith(color: tab.value == value ? c.textStrong : c.textMuted),
                          ),
                          if (tab.count > 0) ...[SizedBox(width: t.space.s), AppBadge(count: tab.count)],
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: t.space.s,
                    right: t.space.s,
                    bottom: 0,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      height: 2,
                      color: tab.value == value ? c.accent : c.accent.withValues(alpha: 0),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
