import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_badge.dart';
import 'app_hover.dart';
import 'app_strip.dart';
import 'middle.dart';

/// A tab for [AppTabs]; `count` is the unread number.
class AppTab<T> {
  const AppTab(this.value, this.label, {this.icon, this.count = 0});

  final T value;
  final String label;

  /// Instead of [label] in the strip.
  final IconData? icon;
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
    final strip = AppStrip.of(context) && tabs.every((x) => x.icon != null);
    final side = strip ? t.space.xs : t.space.s;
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
                    padding: EdgeInsets.symmetric(horizontal: side, vertical: t.space.xs),
                    child: AppHover(
                      borderRadius: BorderRadius.circular(t.radii.m),
                      tooltip: strip ? (tab.count > 0 ? '${tab.label}: ${tab.count}' : tab.label) : null,
                      onTap: () => onChanged(tab.value),
                      child: strip
                          ? Center(
                              // A number would cover the icon.
                              child: AppBadged(
                                count: 0,
                                marked: tab.count > 0,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: t.space.s),
                                  child: Icon(
                                    tab.icon,
                                    size: t.sizes.iconM,
                                    color: tab.value == value ? c.textStrong : c.textMuted,
                                  ),
                                ),
                              ),
                            )
                          : Row(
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
                    left: side,
                    right: side,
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
