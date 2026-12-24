import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_badge.dart';
import 'app_hover.dart';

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
      height: 45,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          for (final tab in tabs)
            Expanded(
              child: AppHover(
                borderRadius: BorderRadius.vertical(top: Radius.circular(t.radii.s)),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(tab.value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: tab.value == value ? c.accent : c.accent.withValues(alpha: 0),
                          width: 3,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          tab.label,
                          style: t.text.label.copyWith(color: tab.value == value ? c.textStrong : c.textMuted),
                        ),
                        if (tab.count > 0) ...[const SizedBox(width: 6), AppBadge(count: tab.count)],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
