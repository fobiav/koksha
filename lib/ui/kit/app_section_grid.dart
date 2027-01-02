import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_divider.dart';
import 'app_hover.dart';
import 'app_scroll_row.dart';
import 'app_text_field.dart';
import 'middle.dart';

/// A part of [AppSectionGrid]: a title and even cells under it.
class AppGridSection {
  const AppGridSection({
    required this.id,
    required this.title,
    required this.tab,
    required this.count,
    required this.cell,
    this.action,
    this.note,
    this.onTabMenu,
  });

  final Object id;
  final String title;

  /// Its picture in the line above, in a square of 32.
  final Widget tab;
  final int count;
  final Widget Function(BuildContext context, int index) cell;

  /// At the right of the title.
  final Widget? action;

  /// In place of cells, while there are none.
  final Widget? note;
  final ValueChanged<Offset>? onTabMenu;
}

/// Many small things to pick from (emoji, stickers): a search, a line of pictures of the sections
/// and one long list of all of them. A picture scrolls to its section, and scrolling marks the one
/// that is being looked at.
class AppSectionGrid extends StatefulWidget {
  const AppSectionGrid({
    super.key,
    required this.sections,
    required this.cell,
    this.columns,
    required this.search,
    required this.searchHint,
    required this.onSearch,
    this.found,
    this.lead,
    this.onAdd,
    this.spread = false,
  });

  final List<AppGridSection> sections;

  /// How large a cell is at least.
  final double cell;

  /// How many are in a row; `null`: as many as fit.
  final int? columns;

  final TextEditingController search;
  final String searchHint;
  final ValueChanged<String> onSearch;

  /// Instead of the sections while something is looked for.
  final AppGridSection? found;

  /// Before the search, in one line with it.
  final Widget? lead;

  /// At the right of the line of pictures; gets the id of the section being looked at.
  final Widget Function(BuildContext context, Object? current)? onAdd;

  /// The pictures take the whole width.
  final bool spread;

  @override
  State<AppSectionGrid> createState() => _AppSectionGridState();
}

class _AppSectionGridState extends State<AppSectionGrid> {
  static const _heading = 32.0, _tab = 40.0, _note = 56.0, _gap = 4.0;

  final _scroll = ScrollController();

  /// On the way to it after a press: what is passed by is not marked.
  Object? _goal;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _go(Object id, double top) async {
    final p = _scroll.position;
    final to = top.clamp(0.0, p.maxScrollExtent);
    setState(() => _goal = id);
    // From afar only the end of the way is shown: everything on it would have to be drawn.
    final far = p.viewportDimension * 3;
    if ((to - p.pixels).abs() > far) _scroll.jumpTo(to + (to > p.pixels ? -far : far));
    await _scroll.animateTo(to, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    if (mounted && _goal == id) setState(() => _goal = null);
  }

  int _current(List<double> tops) {
    if (_goal case final goal?) {
      final at = widget.sections.indexWhere((s) => s.id == goal);
      if (at >= 0) return at;
    }
    final at = _scroll.hasClients ? _scroll.offset : 0.0;
    final end = _scroll.hasClients && _scroll.position.hasContentDimensions && _scroll.position.extentAfter < 1;
    // The last ones may be too short to come to the top.
    return end && at > 0 ? tops.length - 1 : tops.lastIndexWhere((y) => y <= at + _heading / 2);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final w = widget;
    return LayoutBuilder(
      builder: (context, area) {
        final columns = w.columns ?? ((area.maxWidth + _gap) / (w.cell + _gap)).floor().clamp(1, 100);
        final height = w.columns == null ? w.cell : (area.maxWidth - _gap * (columns - 1)) / columns;
        var top = 0.0;
        final tops = [
          for (final s in w.sections)
            () {
              final at = top, rows = (s.count / columns).ceil();
              top += _heading + (rows > 0 ? rows * (height + _gap) : (s.note == null ? 0 : _note));
              return at;
            }(),
        ];
        final found = w.found;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: t.space.s,
              children: [
                ?w.lead,
                Expanded(
                  child: AppTextField(search: true, controller: w.search, hint: w.searchHint, onChanged: w.onSearch),
                ),
              ],
            ),
            SizedBox(height: t.space.s),
            if (found == null) ...[
              ListenableBuilder(
                listenable: _scroll,
                builder: (context, _) => _tabs(context, tops, tops.isEmpty ? -1 : _current(tops)),
              ),
              SizedBox(height: t.space.xs),
              const AppDivider(),
            ],
            Expanded(
              child: found != null
                  ? found.count == 0
                        ? Center(child: found.note)
                        : CustomScrollView(key: ValueKey(w.search.text), slivers: [_cells(found, columns, height)])
                  : CustomScrollView(
                      controller: _scroll,
                      slivers: [
                        for (final s in w.sections) ...[
                          SliverToBoxAdapter(child: _title(t, s)),
                          if (s.count > 0)
                            _cells(s, columns, height)
                          else if (s.note case final note?)
                            SliverToBoxAdapter(
                              child: SizedBox(
                                height: _note,
                                child: Center(child: note),
                              ),
                            ),
                        ],
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _title(AppTokens t, AppGridSection s) => SizedBox(
    height: _heading,
    child: Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Row(
        children: [
          Expanded(
            child: AppLine(s.title, style: t.text.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          ?s.action,
        ],
      ),
    ),
  );

  Widget _cells(AppGridSection s, int columns, double height) => SliverPadding(
    padding: const EdgeInsets.only(bottom: _gap),
    sliver: SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: height,
        mainAxisSpacing: _gap,
        crossAxisSpacing: _gap,
      ),
      itemCount: s.count,
      itemBuilder: s.cell,
    ),
  );

  Widget _tabs(BuildContext context, List<double> tops, int current) {
    final t = context.tokens;
    final tabs = [
      for (final (i, s) in widget.sections.indexed)
        AppInk(
          tooltip: s.title,
          borderRadius: BorderRadius.circular(t.radii.m),
          onTap: () => _go(s.id, tops[i]),
          onMenu: s.onTabMenu,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: widget.spread ? 32 : _tab,
            height: _tab,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.colors.active.withValues(alpha: i == current ? t.colors.active.a : 0),
              borderRadius: BorderRadius.circular(t.radii.m),
            ),
            child: s.tab,
          ),
        ),
    ];
    final add = widget.onAdd;
    return SizedBox(
      height: _tab,
      child: Row(
        children: [
          Expanded(
            child: widget.spread
                ? Row(
                    children: [for (final tab in tabs) Expanded(child: Center(child: tab))],
                  )
                : AppScrollRow(current: current < 0 ? null : current, children: tabs),
          ),
          if (add != null) ...[
            SizedBox(width: t.space.xs),
            add(context, current < 0 ? null : widget.sections[current].id),
          ],
        ],
      ),
    );
  }
}
