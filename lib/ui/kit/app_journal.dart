import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'middle.dart';

/// Lines of a journal: letters of one width, no wrapping, scrolled both ways, can be copied. Fills
/// the height given to it.
class AppJournal extends StatefulWidget {
  const AppJournal(this.text, {super.key});

  final String text;

  @override
  State<AppJournal> createState() => _AppJournalState();
}

class _AppJournalState extends State<AppJournal> {
  final _across = ScrollController();
  final _down = ScrollController();

  /// A journal of an hour may have thousands of lines, only those on the screen are laid out.
  late List<String> _lines = widget.text.trimRight().split('\n');
  late int _longest = _length();

  int _length() => _lines.fold(0, (n, s) => s.length > n ? s.length : n);

  @override
  void didUpdateWidget(AppJournal old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text) return;
    _lines = widget.text.trimRight().split('\n');
    _longest = _length();
  }

  @override
  void dispose() {
    _across.dispose();
    _down.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = t.text.caption.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Consolas', 'Courier New'],
      color: t.colors.text,
    );
    final letter = TextPainter(
      text: TextSpan(text: 'M' * 100, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = letter.width / 100 * (_longest + 1);
    letter.dispose();
    return ClipRRect(
      borderRadius: BorderRadius.circular(t.radii.m),
      child: ColoredBox(
        color: t.colors.surfaceRaised,
        child: LayoutBuilder(
          builder: (context, box) => SelectionArea(
            child: Scrollbar(
              controller: _down,
              notificationPredicate: (n) => n.depth == 1,
              child: SingleChildScrollView(
                controller: _across,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: width + 2 * t.space.m > box.maxWidth ? width + 2 * t.space.m : box.maxWidth,
                  child: ListView.builder(
                    controller: _down,
                    padding: EdgeInsets.all(t.space.m),
                    itemCount: _lines.length,
                    itemBuilder: (_, i) => AppLine(_lines[i], style: style, maxLines: 1),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
