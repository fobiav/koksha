import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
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
  });

  final List<AppSegment<T>> segments;
  final T value;

  /// `null`: the choice is not available now.
  final ValueChanged<T>? onChanged;

  /// Options share the full width equally ("Log in" and "Sign up" tabs).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    Widget segment(AppSegment<T> s) => AppHover(
      borderRadius: BorderRadius.circular(t.radii.s),
      onTap: onChanged == null ? null : () => onChanged!(s.value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        alignment: expand ? Alignment.center : null,
        padding: EdgeInsets.symmetric(horizontal: t.space.m, vertical: t.space.s - (expand ? 0 : 2)),
        decoration: BoxDecoration(
          color: s.value == value ? c.active : c.active.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(t.radii.s),
        ),
        child: AppLine(s.label, style: t.text.label.copyWith(color: s.value == value ? c.textStrong : c.textMuted)),
      ),
    );
    final bar = Container(
      padding: EdgeInsets.all(t.space.xs),
      decoration: BoxDecoration(color: c.background, borderRadius: BorderRadius.circular(t.radii.m)),
      // Wrap, not Row: on a narrow screen options move to a new line.
      child: expand
          ? Row(
              spacing: t.space.xs,
              children: [for (final s in segments) Expanded(child: segment(s))],
            )
          : Wrap(spacing: t.space.xs, runSpacing: t.space.xs, children: [for (final s in segments) segment(s)]),
    );
    return onChanged == null ? Opacity(opacity: 0.45, child: bar) : bar;
  }
}
