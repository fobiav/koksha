import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_scroll_row.dart';
import 'middle.dart';

/// An option in [AppSegmented].
class AppSegment<T> {
  const AppSegment(this.value, this.label);
  final T value;
  final String label;
}

/// Choosing one of several options (like the login tabs).
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.expand = false,
    this.small = false,
    this.scroll = false,
  });

  final List<AppSegment<T>> segments;
  final T value;

  /// `null`: the choice is not available now.
  final ValueChanged<T>? onChanged;

  /// Options share the full width equally ("Log in" and "Sign up" tabs).
  final bool expand;

  /// At the right of a row of settings: low, with equal narrow options.
  final bool small;

  /// There are many of them for a narrow screen: one row that is scrolled.
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    // In a light theme the usual colour of what is chosen is lost on the bar.
    final (chosen, onChosen) = contrastOf(c.rowActiveSeen, c.surfaceRaised) < 1.2
        ? (c.accent, c.onAccent)
        : (c.rowActive, c.onRowActive);
    final inner = BorderRadius.circular(t.radii.inside(t.radii.m, t.space.xs));
    Widget segment(AppSegment<T> s) => AppHover(
      borderRadius: inner,
      onTap: onChanged == null ? null : () => onChanged!(s.value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        // Together with the edges as tall as a field.
        height: t.sizes.row - 2 * t.space.xs * (small && !t.touch ? 2 : 1),
        width: small ? 52 * t.textScale : null,
        padding: EdgeInsets.symmetric(horizontal: small ? t.space.xxs : t.space.m),
        decoration: BoxDecoration(color: s.value == value ? chosen : chosen.withValues(alpha: 0), borderRadius: inner),
        child: Center(
          widthFactor: expand ? null : 1,
          child: AppLine(
            s.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (small ? t.text.caption.copyWith(fontWeight: t.text.label.fontWeight) : t.text.label).copyWith(
              color: s.value == value ? onChosen : c.textMuted,
            ),
          ),
        ),
      ),
    );
    final bar = Container(
      padding: EdgeInsets.all(t.space.xs),
      decoration: BoxDecoration(color: c.surfaceRaised, borderRadius: BorderRadius.circular(t.radii.m)),
      // Wrap, not Row: on a narrow screen options move to a new line.
      child: scroll
          ? AppScrollRow(
              current: segments.indexWhere((s) => s.value == value),
              children: [for (final s in segments) segment(s)],
            )
          : expand
          ? Row(
              spacing: t.space.xs,
              children: [for (final s in segments) Expanded(child: segment(s))],
            )
          : Wrap(spacing: t.space.xs, runSpacing: t.space.xs, children: [for (final s in segments) segment(s)]),
    );
    return onChanged == null ? Opacity(opacity: 0.45, child: bar) : bar;
  }
}
