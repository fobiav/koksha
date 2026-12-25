import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_text_field.dart';
import 'emoji_data.dart';
import 'middle.dart';

/// Emoji picker: search by words, group tabs, a grid.
class AppEmojiPicker extends StatefulWidget {
  const AppEmojiPicker({super.key, required this.onPicked, required this.searchHint, this.recent = const []});

  final ValueChanged<String> onPicked;
  final String searchHint;

  /// Recent ones are the first tab (if any).
  final List<String> recent;

  @override
  State<AppEmojiPicker> createState() => _AppEmojiPickerState();
}

class _AppEmojiPickerState extends State<AppEmojiPicker> {
  final _search = TextEditingController();
  int _group = 0;
  String _query = '';
  List<EmojiGroup> _groups = const [];
  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language == _language) return;
    _language = language;
    loadEmoji(language).then((groups) {
      if (mounted && language == _language) setState(() => _groups = groups);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<String> get _items {
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      return [
        for (final g in _groups)
          for (final e in g.items)
            if (e.substring(e.indexOf('|') + 1).contains(q)) e.substring(0, e.indexOf('|')),
      ];
    }
    final hasRecent = widget.recent.isNotEmpty;
    if (hasRecent && _group == 0) return widget.recent;
    final index = _group - (hasRecent ? 1 : 0);
    if (index >= _groups.length) return const [];
    final g = _groups[index];
    return [for (final e in g.items) e.substring(0, e.indexOf('|'))];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final hasRecent = widget.recent.isNotEmpty;
    final tabs = <(String, String)>[
      if (hasRecent) (widget.recent.first, ''),
      for (final g in _groups) (g.items.first.substring(0, g.items.first.indexOf('|')), g.title),
    ];
    final items = _items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(controller: _search, hint: widget.searchHint, onChanged: (v) => setState(() => _query = v)),
        SizedBox(height: t.space.s),
        if (_query.isEmpty)
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: (_, i) {
                final tab = tabs[i];
                return AppInk(
                  tooltip: tab.$2,
                  borderRadius: BorderRadius.circular(t.radii.s),
                  onTap: () => setState(() => _group = i),
                  child: Container(
                    width: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == _group ? c.active : null,
                      borderRadius: BorderRadius.circular(t.radii.s),
                    ),
                    child: AppLine.emoji(tab.$1, style: t.text.body.copyWith(fontSize: 18)),
                  ),
                );
              },
            ),
          ),
        SizedBox(height: t.space.xs),
        Expanded(
          child: _groups.isEmpty
              ? const SizedBox.shrink()
              : items.isEmpty
              ? const Center(child: AppIcon(AppIcons.search, tone: AppIconTone.muted))
              : GridView.extent(
                  maxCrossAxisExtent: 40,
                  children: [
                    for (final e in items)
                      AppInk(
                        borderRadius: BorderRadius.circular(t.radii.s),
                        onTap: () => widget.onPicked(e),
                        child: Center(child: AppLine(e, style: t.text.body.copyWith(fontSize: 22))),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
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
