import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_text.dart';
import 'middle.dart';

/// Opens an [AppPickDialog].
Future<T?> showAppPickDialog<T>(BuildContext context, WidgetBuilder builder) =>
    showDialog<T>(context: context, barrierColor: Colors.black.withValues(alpha: 0.73), builder: builder);

/// Choosing from a long list with settings next to it. The size does not depend on what is inside:
/// only the list scrolls, the settings and the buttons are always seen.
///
/// Nothing changes its place while the window is resized.
class AppPickDialog extends StatelessWidget {
  const AppPickDialog({
    super.key,
    required this.title,
    required this.sections,
    required this.options,
    required this.hint,
    required this.actions,
  });

  final String title;

  /// Parts of the list: [AppFoldSection].
  final List<Widget> sections;

  /// The settings, in one low row.
  final Widget options;

  /// To the left of the buttons: what is chosen or what to do.
  final String hint;
  final List<Widget> actions;

  /// Smaller only when the window itself is.
  static const _size = Size(860, 620);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final line = BorderSide(color: c.border);
    return Dialog(
      backgroundColor: c.window,
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      elevation: 24,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radii.l)),
      child: ConstrainedBox(
        constraints: BoxConstraints.loose(_size),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 14, 8),
              child: Row(
                children: [
                  Expanded(child: AppLine(title, style: t.text.title)),
                  AppIconButton(
                    icon: AppIcons.close,
                    tooltip: L10n.of(context).close,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.background,
                  border: Border(top: line, bottom: line),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: CustomScrollView(
                    slivers: [
                      for (final s in sections)
                        SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 20), sliver: s),
                      const SliverToBoxAdapter(child: SizedBox(height: 10)),
                    ],
                  ),
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0), child: options),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Row(
                spacing: t.space.s,
                children: [
                  Expanded(
                    child: AppLine(hint, style: t.text.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  ...actions,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A caption under a field that takes [lines] lines however short it is: a change of the choice
/// moves nothing around it.
class AppFieldNote extends StatelessWidget {
  const AppFieldNote(this.text, {super.key, required this.lines});

  final String text;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final style = context.tokens.text.caption;
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: (line * lines).ceilToDouble()),
      child: AppText.caption(text),
    );
  }
}

/// Settings that have no meaning now: they stay in their place, pale.
class AppDimmed extends StatelessWidget {
  const AppDimmed({super.key, required this.dimmed, required this.child});

  final bool dimmed;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(opacity: dimmed ? 0.45 : 1, child: child);
}

/// A part of a scrolled list under a heading that folds it. The heading stays at the top while its
/// part is scrolled.
class AppFoldSection extends StatelessWidget {
  const AppFoldSection({
    super.key,
    required this.title,
    required this.count,
    required this.open,
    required this.onToggle,
    required this.child,
  });

  final String title;

  /// How many there are, seen when folded too.
  final int count;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) => SliverMainAxisGroup(
    slivers: [
      SliverPersistentHeader(
        pinned: true,
        delegate: _Heading(
          title: title,
          count: count,
          open: open,
          onToggle: onToggle,
          height: 18 + MediaQuery.textScalerOf(context).scale(context.tokens.text.label.fontSize!) * 1.6,
          tokens: context.tokens,
        ),
      ),
      if (open) SliverToBoxAdapter(child: child),
    ],
  );
}

class _Heading extends SliverPersistentHeaderDelegate {
  _Heading({
    required this.title,
    required this.count,
    required this.open,
    required this.onToggle,
    required this.height,
    required this.tokens,
  });

  final String title;
  final int count;
  final bool open;
  final VoidCallback onToggle;
  final double height;
  final AppTokens tokens;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final t = tokens;
    final c = t.colors;
    return Container(
      height: height,
      color: c.background,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Semantics(
          expanded: open,
          child: AppHover(
            borderRadius: BorderRadius.circular(t.radii.s),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            onTap: onToggle,
            child: Row(
              children: [
                Icon(open ? AppIcons.chevronDown : AppIcons.next, size: 16, color: c.textMuted),
                const SizedBox(width: 6),
                AppText.section(title),
                const SizedBox(width: 6),
                Expanded(
                  child: AppLine('$count', style: t.text.caption.copyWith(color: c.textFaint)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_Heading old) =>
      title != old.title ||
      count != old.count ||
      open != old.open ||
      height != old.height ||
      !identical(tokens, old.tokens);
}
