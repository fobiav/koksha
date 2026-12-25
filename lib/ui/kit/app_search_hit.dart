import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_rows.dart';
import 'middle.dart';

/// A found message: who, when and the place with the words, which are marked.
class AppSearchHit extends StatelessWidget {
  const AppSearchHit({
    super.key,
    required this.leading,
    required this.name,
    required this.time,
    required this.text,
    required this.words,
    required this.onTap,
    this.selected = false,
  });

  final Widget leading;
  final String name;
  final String time;
  final String text;

  /// What was looked for: marked in [text] whatever the case.
  final List<String> words;

  /// The one shown in the chat.
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final body = t.text.body.copyWith(color: c.text);
    return AppLitRow(
      selected: selected,
      chosen: c.accent.withValues(alpha: 0.14),
      onTap: onTap,
      builder: (_, _) => Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space.m, vertical: t.space.s),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            leading,
            SizedBox(width: t.space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppLine(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: body.copyWith(fontWeight: FontWeight.w600, color: c.textStrong),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppLine(time, style: t.text.caption),
                    ],
                  ),
                  const SizedBox(height: 2),
                  AppLifted(
                    style: body,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          for (final p in markedParts(text, words))
                            TextSpan(
                              text: p.text,
                              style: p.marked
                                  ? TextStyle(
                                      backgroundColor: c.accent.withValues(alpha: 0.35),
                                      color: c.textStrong,
                                      fontWeight: FontWeight.w600,
                                    )
                                  : null,
                            ),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: body,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How much text stays before the first found word.
const _before = 40;

/// [text] in pieces, the ones with [words] marked. A long beginning without
/// them is cut off.
List<({String text, bool marked})> markedParts(String text, List<String> words) {
  String folded(String s) => s.toLowerCase().replaceAll('ё', 'е');
  final low = folded(text);
  final wanted = [
    for (final w in words)
      if (w.isNotEmpty) folded(w),
  ];
  // In a few languages a small letter is longer than its capital: places would
  // not match.
  if (low.length != text.length || wanted.isEmpty) return [(text: text, marked: false)];

  final marks = List.filled(low.length, false);
  int? first;
  for (final w in wanted) {
    for (var i = low.indexOf(w); i >= 0; i = low.indexOf(w, i + w.length)) {
      marks.fillRange(i, i + w.length, true);
      if (first == null || i < first) first = i;
    }
  }
  var from = 0;
  if (first != null && first > _before) {
    final space = text.indexOf(' ', first - _before);
    from = space >= 0 && space < first ? space + 1 : first;
  }
  final out = <({String text, bool marked})>[];
  if (from > 0) out.add((text: '…', marked: false));
  for (var i = from; i < text.length;) {
    var end = i + 1;
    while (end < text.length && marks[end] == marks[i]) {
      end++;
    }
    out.add((text: text.substring(i, end), marked: marks[i]));
    i = end;
  }
  return out;
}
