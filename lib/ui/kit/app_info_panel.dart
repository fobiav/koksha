import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'middle.dart';

/// A small panel over the chats: an icon, a value, a few words. With [cells] it is a card with a row
/// of small columns, for example hours.
class AppInfoPanel extends StatelessWidget {
  const AppInfoPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.side = '',
    this.cells = const [],
    this.tooltip,
    this.onTap,
  });

  /// One of [icons], or an emoji.
  final String icon;
  final String title;
  final String text;

  /// At the right edge; in a card it is under [text].
  final String side;
  final List<({String top, String icon, String bottom})> cells;
  final String? tooltip;
  final VoidCallback? onTap;

  static const icons = {
    'sun': AppIcons.sun,
    'cloud-sun': AppIcons.cloudSun,
    'cloud': AppIcons.cloud,
    'fog': AppIcons.fog,
    'rain': AppIcons.rain,
    'snow': AppIcons.snow,
    'storm': AppIcons.storm,
    'pin': AppIcons.mapPin,
  };

  Widget _icon(AppColors c, String name, double size) => switch (icons[name]) {
    null when name.isEmpty => const SizedBox.shrink(),
    null => AppLine.emoji(name, style: TextStyle(fontSize: size * 0.8)),
    final icon => Icon(
      icon,
      size: size,
      color: switch (name) {
        'sun' || 'cloud-sun' || 'storm' => c.warning,
        'rain' || 'snow' => c.accentStrong,
        _ => c.textMuted,
      },
    ),
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final card = cells.isNotEmpty;
    AppLine line(String text, TextStyle style) =>
        AppLine(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);
    final first = Row(
      spacing: t.space.s,
      children: [
        _icon(c, icon, card ? 32 : t.sizes.iconM),
        if (title.isNotEmpty) line(title, card ? t.text.title : t.text.bodyStrong),
        Expanded(
          child: card
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    line(text, t.text.muted.copyWith(color: c.text)),
                    if (side.isNotEmpty) line(side, t.text.caption),
                  ],
                )
              : line(text, title.isEmpty ? t.text.muted : t.text.body),
        ),
        if (!card && side.isNotEmpty) line(side, t.text.caption),
      ],
    );
    return AppInk(
      color: c.surfaceRaised,
      borderRadius: BorderRadius.circular(card ? t.radii.l : t.radii.m),
      tooltip: tooltip,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: t.space.m, vertical: card ? t.space.m : 0),
        child: !card
            ? SizedBox(height: t.sizes.row, child: first)
            : Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  first,
                  Row(
                    children: [
                      for (final x in cells)
                        Expanded(
                          child: Column(
                            spacing: t.space.xs,
                            children: [
                              line(x.top, t.text.caption),
                              _icon(c, x.icon, t.sizes.iconS),
                              line(x.bottom, t.text.caption.copyWith(color: c.text, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
