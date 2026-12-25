import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_text_field.dart';
import 'emoji_data.dart';
import 'middle.dart';

/// Emoji picker: search by words and one long list of all groups; the tabs scroll to a group.
class AppEmojiPicker extends StatefulWidget {
  const AppEmojiPicker({
    super.key,
    required this.onPicked,
    required this.searchHint,
    this.recent = const [],
    this.recentTitle = '',
  });

  final ValueChanged<String> onPicked;
  final String searchHint;

  /// Recent ones are above all others (if any).
  final List<String> recent;
  final String recentTitle;

  @override
  State<AppEmojiPicker> createState() => _AppEmojiPickerState();
}

class _AppEmojiPickerState extends State<AppEmojiPicker> {
  static const _heading = 30.0;
  static const _cell = 40.0;

  final _search = TextEditingController();
  final _scroll = ScrollController();

  /// As they were on opening: picking must not move the list under the mouse.
  late final List<String> _recent = widget.recent;
  String _query = '';
  List<EmojiGroup> _groups = const [];
  List<String> _found = const [];
  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language == _language) return;
    _language = language;
    loadEmoji(language).then((groups) {
      if (mounted && language == _language) {
        setState(() {
          _groups = groups;
          _found = searchEmoji(groups, _query);
        });
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _find(String query) {
    setState(() {
      _query = query.trim();
      _found = _query.isEmpty ? const [] : searchEmoji(_groups, _query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final sections = [
      if (_recent.isNotEmpty) (icon: '', title: widget.recentTitle, items: _recent),
      for (final g in _groups)
        (icon: g.items.first.emoji, title: _capital(g.title), items: [for (final i in g.items) i.emoji]),
    ];
    return LayoutBuilder(
      builder: (context, area) {
        final columns = (area.maxWidth / _cell).floor().clamp(1, 100);
        var top = 0.0;
        final tops = [
          for (final s in sections)
            () {
              final at = top;
              top += _heading + (s.items.length / columns).ceil() * _cell;
              return at;
            }(),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(controller: _search, hint: widget.searchHint, onChanged: _find),
            SizedBox(height: t.space.s),
            if (_query.isEmpty) _tabs(t, sections, tops),
            SizedBox(height: t.space.xs),
            Expanded(
              child: _groups.isEmpty
                  ? const SizedBox.shrink()
                  : _query.isEmpty
                  ? CustomScrollView(
                      controller: _scroll,
                      slivers: [
                        for (final s in sections) ...[
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: _heading,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: AppLine(s.title, style: t.text.caption, maxLines: 1),
                                ),
                              ),
                            ),
                          ),
                          _grid(t, columns, s.items),
                        ],
                      ],
                    )
                  : _found.isEmpty
                  ? const Center(child: AppIcon(AppIcons.search, tone: AppIconTone.muted))
                  : CustomScrollView(slivers: [_grid(t, columns, _found)]),
            ),
          ],
        );
      },
    );
  }

  static String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  Widget _tabs(AppTokens t, List<({String icon, String title, List<String> items})> sections, List<double> tops) =>
      SizedBox(
        height: 36,
        child: ListenableBuilder(
          listenable: _scroll,
          builder: (context, _) {
            final at = _scroll.hasClients ? _scroll.offset : 0.0;
            final end = _scroll.hasClients && _scroll.position.hasContentDimensions && _scroll.position.extentAfter < 1;
            // The last groups may be too short to come to the top.
            final current = end && at > 0 ? tops.length - 1 : tops.lastIndexWhere((y) => y <= at + 1);
            return Row(
              children: [
                for (final (i, s) in sections.indexed)
                  Expanded(
                    child: Center(
                      child: AppInk(
                        tooltip: s.title,
                        borderRadius: BorderRadius.circular(t.radii.s),
                        onTap: () => _scroll.jumpTo(tops[i].clamp(0, _scroll.position.maxScrollExtent)),
                        child: Container(
                          width: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == current ? t.colors.active : null,
                            borderRadius: BorderRadius.circular(t.radii.s),
                          ),
                          child: s.icon.isEmpty
                              ? const AppIcon(AppIcons.recent)
                              : AppLine.emoji(s.icon, style: t.text.body.copyWith(fontSize: 18)),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );

  Widget _grid(AppTokens t, int columns, List<String> items) => SliverGrid.builder(
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisExtent: _cell),
    itemCount: items.length,
    itemBuilder: (_, i) => Padding(
      padding: EdgeInsets.all(t.space.xxs),
      child: AppInk(
        borderRadius: BorderRadius.circular(t.radii.s),
        onTap: () => widget.onPicked(items[i]),
        child: Center(child: AppLine(items[i], style: t.text.body.copyWith(fontSize: 22))),
      ),
    ),
  );
}

/// A large emoji button: quick reactions in the message menu.
class AppEmojiButton extends StatelessWidget {
  const AppEmojiButton({super.key, required this.emoji, required this.onTap});

  final String emoji;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppInk(
      borderRadius: BorderRadius.circular(t.radii.s),
      onTap: onTap,
      child: SizedBox(
        width: 36,
        height: 36,
        child: Center(child: AppLine.emoji(emoji, style: t.text.body.copyWith(fontSize: 21, height: 1.2))),
      ),
    );
  }
}
