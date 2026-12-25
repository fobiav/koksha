import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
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
    return Dialog(
      backgroundColor: c.surface,
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      elevation: t.lift,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(t.radii.l)),
      child: ConstrainedBox(
        constraints: BoxConstraints.loose(_size),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(t.space.l, t.space.s, t.space.s, t.space.s),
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
              child: ColoredBox(
                color: c.background,
                child: CustomScrollView(
                  slivers: [
                    ...sections,
                    SliverToBoxAdapter(child: SizedBox(height: t.space.s)),
                  ],
                ),
              ),
            ),
            Padding(padding: EdgeInsets.fromLTRB(t.space.l, t.space.m, t.space.l, 0), child: options),
            Padding(
              padding: EdgeInsets.all(t.space.l),
              child: Row(
                spacing: t.space.s,
                children: [
                  Expanded(
                    child: AppLine(hint, style: t.text.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  AppButtons(children: actions),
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
          height: context.tokens.sizes.row,
          tokens: context.tokens,
        ),
      ),
      if (open)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: context.tokens.space.l),
            child: child,
          ),
        ),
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
        padding: EdgeInsets.symmetric(horizontal: t.space.s, vertical: t.space.xs),
        child: Semantics(
          expanded: open,
          child: AppHover(
            borderRadius: BorderRadius.circular(t.radii.m),
            onTap: onToggle,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: t.space.s),
              child: Row(
                children: [
                  Icon(open ? AppIcons.chevronDown : AppIcons.next, size: t.sizes.iconS, color: c.textMuted),
                  SizedBox(width: t.space.s),
                  AppText.section(title),
                  SizedBox(width: t.space.s),
                  Expanded(
                    child: AppLine('$count', style: t.text.caption.copyWith(color: c.textFaint)),
                  ),
                ],
              ),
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
