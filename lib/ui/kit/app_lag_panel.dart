import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'middle.dart';

/// One line of [AppLagPanel]. With [part] (0…1 of the whole) it has a bar, so the longest step is
/// seen without reading; [hot]: this is where the time goes.
class AppLagRow {
  const AppLagRow(this.label, this.value, {this.part, this.hot = false});

  final String label;
  final String value;
  final double? part;
  final bool hot;
}

class AppLagGroup {
  const AppLagGroup(this.title, this.value, this.rows);

  final String title;
  final String value;
  final List<AppLagRow> rows;
}

/// Numbers over the picture of a stream: what the delay is made of. Light on dark in any theme.
class AppLagPanel extends StatelessWidget {
  const AppLagPanel({super.key, required this.groups, this.note});

  final List<AppLagGroup> groups;
  final String? note;

  static const _light = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final quiet = t.text.caption.copyWith(color: _light.withValues(alpha: 0.7));
    final strong = t.text.bodyStrong.copyWith(color: _light);
    Widget line(String label, String value, TextStyle left, TextStyle right) => Row(
      spacing: 12,
      children: [
        Expanded(
          child: AppLine(label, style: left, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        AppLine(value, style: right),
      ],
    );
    return Container(
      width: 280,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xCC000000), borderRadius: BorderRadius.circular(t.radii.l)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          for (final g in groups)
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                line(g.title, g.value, strong, strong),
                for (final r in g.rows)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 4,
                    children: [
                      line(r.label, r.value, quiet, t.text.caption.copyWith(color: r.hot ? c.warning : _light)),
                      if (r.part case final part?)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(t.radii.s),
                          child: SizedBox(
                            height: 4,
                            child: ColoredBox(
                              color: _light.withValues(alpha: 0.15),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: part.clamp(0, 1),
                                child: ColoredBox(color: r.hot ? c.warning : c.accentStrong),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          if (note case final note?) AppLine(note, style: quiet),
        ],
      ),
    );
  }
}
