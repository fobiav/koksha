import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_section_grid.dart';
import 'emoji_data.dart';
import 'middle.dart';

/// Emoji picker: search by words and one long list of all groups.
class AppEmojiPicker extends StatefulWidget {
  const AppEmojiPicker({
    super.key,
    required this.onPicked,
    required this.searchHint,
    this.recent = const [],
    this.recentTitle = '',
    this.lead,
  });

  final ValueChanged<String> onPicked;
  final String searchHint;

  /// Recent ones are above all others (if any).
  final List<String> recent;
  final String recentTitle;

  /// Before the search, in one line with it.
  final Widget? lead;

  @override
  State<AppEmojiPicker> createState() => _AppEmojiPickerState();
}

class _AppEmojiPickerState extends State<AppEmojiPicker> {
  static const _cell = 36.0;

  final _search = TextEditingController();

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
    super.dispose();
  }

  void _find(String query) {
    setState(() {
      _query = query.trim();
      _found = _query.isEmpty ? const [] : searchEmoji(_groups, _query);
    });
  }

  @override
  Widget build(BuildContext context) => AppSectionGrid(
    cell: _cell,
    spread: true,
    lead: widget.lead,
    search: _search,
    searchHint: widget.searchHint,
    onSearch: _find,
    found: _query.isEmpty || _groups.isEmpty
        ? null
        : _section('', '', _found, note: const AppIcon(AppIcons.search, tone: AppIconTone.muted)),
    sections: [
      if (_recent.isNotEmpty) _section('', widget.recentTitle, _recent),
      for (final g in _groups) _section(g.items.first.emoji, _capital(g.title), [for (final i in g.items) i.emoji]),
    ],
  );

  AppGridSection _section(String icon, String title, List<String> items, {Widget? note}) => AppGridSection(
    id: icon,
    title: title,
    tab: switch (icon) {
      '' => const AppIcon(AppIcons.recent),
      _ => AppEmojiText(icon, size: 18),
    },
    count: items.length,
    note: note,
    cell: (context, i) => AppInk(
      borderRadius: BorderRadius.circular(context.tokens.radii.s),
      onTap: () => widget.onPicked(items[i]),
      child: Center(child: AppEmojiText(items[i], size: 22)),
    ),
  );

  static String _capital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// One emoji of the given size.
class AppEmojiText extends StatelessWidget {
  const AppEmojiText(this.emoji, {super.key, required this.size});

  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) =>
      AppLine.emoji(emoji, style: context.tokens.text.body.copyWith(fontSize: size, height: 1.2));
}

/// A large emoji button: quick reactions in the message menu.
class AppEmojiButton extends StatelessWidget {
  const AppEmojiButton({super.key, required this.emoji, required this.onTap});

  final String emoji;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppInk(
      circle: true,
      onTap: onTap,
      child: SizedBox(width: 36, height: 36, child: Center(child: AppEmojiText(emoji, size: 21))),
    );
  }
}
