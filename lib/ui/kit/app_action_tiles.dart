import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_card.dart';
import 'app_hover.dart';
import 'middle.dart';

/// One of the [AppActionTiles].
class AppActionTile {
  const AppActionTile({required this.icon, required this.label, required this.onTap, this.count});

  final IconData icon;
  final String label;

  /// Gets the place of the tile, for a menu; `null`: cannot be pressed.
  final ValueChanged<Rect>? onTap;

  /// A small number at the icon.
  final int? count;
}

/// What can be done, as even tiles in one row over the whole width.
class AppActionTiles extends StatelessWidget {
  const AppActionTiles(this.tiles, {super.key});

  final List<AppActionTile> tiles;

  static const _height = 64.0;

  @override
  Widget build(BuildContext context) => Row(
    spacing: context.tokens.space.s,
    children: [for (final tile in tiles) Expanded(child: Builder(builder: (context) => _tile(context, tile)))],
  );

  Widget _tile(BuildContext context, AppActionTile tile) {
    final t = context.tokens;
    final c = t.colors;
    final on = tile.onTap;
    return Opacity(
      opacity: on == null ? 0.4 : 1,
      child: AppInk(
        color: AppLayer.cardOn(context),
        borderRadius: BorderRadius.circular(t.radii.l),
        onTap: on == null
            ? null
            : () {
                final box = context.findRenderObject()! as RenderBox;
                on(box.localToGlobal(Offset.zero) & box.size);
              },
        child: SizedBox(
          height: _height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(tile.icon, size: 20, color: c.accentStrong),
                    if (tile.count case final n?)
                      PositionedDirectional(
                        start: 24,
                        top: -4,
                        child: AppLine('$n', style: t.text.caption.copyWith(color: c.accentStrong)),
                      ),
                  ],
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AppLine(
                    tile.label,
                    // A quarter of a phone is narrow.
                    style: t.touch ? t.text.caption.copyWith(color: c.text, fontWeight: FontWeight.w600) : t.text.label,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Short facts side by side on one plate: a caption with what it says under it.
class AppFacts extends StatelessWidget {
  const AppFacts(this.facts, {super.key});

  final List<(String caption, String text)> facts;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      child: Wrap(
        spacing: t.space.xl,
        runSpacing: t.space.s,
        children: [
          for (final (caption, text) in facts)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppLine(caption, style: t.text.caption),
                SelectableText(text, style: t.text.body),
              ],
            ),
        ],
      ),
    );
  }
}
