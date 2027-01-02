import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_badge.dart';
import 'app_rows.dart';
import 'app_strip.dart';
import 'app_tooltip.dart';
import 'middle.dart';

/// A server channel row: icon and name.
class AppChannelRow extends StatelessWidget {
  const AppChannelRow({
    super.key,
    required this.icon,
    required this.title,
    this.live = false,
    this.strong = false,
    this.selected = false,
    this.unread = 0,
    this.muted = false,
    this.called = false,
    this.trailing,
    this.onTap,
    this.onMenu,
  });

  final IconData icon;
  final String title;

  /// A call is on in the channel: the icon is green.
  final bool live;

  /// There is unread: the name is brighter.
  final bool strong;
  final bool selected;

  /// For the strip: there is no room for [trailing] in it.
  final int unread;
  final bool muted;

  /// The reader is called in something unread.
  final bool called;
  final Widget? trailing;
  final VoidCallback? onTap;
  final void Function(Offset position)? onMenu;

  /// A look may make the chosen row dark in a light theme: icons on it take the colour of its text.
  Widget _onChosen(BuildContext context, Widget end) {
    final t = context.tokens;
    final c = t.colors;
    final on = c.onRowActive;
    final lost = selected && contrastOf(c.textMuted, c.rowActiveSeen) < 2.5;
    return Theme(
      data: lost
          ? Theme.of(context).copyWith(
              extensions: [
                t.copyWith(
                  colors: c.withOverrides({
                    'text': on,
                    'textMuted': on,
                    'textStrong': on,
                    'hover': on.withValues(alpha: 0.16),
                    'active': on.withValues(alpha: 0.24),
                  }),
                ),
              ],
            )
          : Theme.of(context),
      child: end,
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = this;
    final t = context.tokens;
    final c = t.colors;
    if (AppStrip.of(context)) {
      return AppTooltip(
        message: w.title,
        byMouse: true,
        child: AppLitRow(
          selected: w.selected,
          onTap: w.onTap,
          onMenu: w.onMenu,
          builder: (_, hover) {
            final fg = w.selected ? c.onRowActive : (w.strong ? c.textStrong : (hover ? c.text : c.textMuted));
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: t.space.xs, vertical: t.space.s),
              child: Column(
                spacing: t.space.xs,
                children: [
                  AppBadged(
                    count: w.unread,
                    muted: w.muted,
                    marked: w.strong,
                    called: w.called,
                    child: SizedBox(
                      // The number stands beside the icon.
                      width: 3 * t.sizes.iconM,
                      child: Icon(w.icon, size: t.sizes.iconM, color: w.live ? c.success : fg),
                    ),
                  ),
                  AppLine(
                    w.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.text.caption.copyWith(color: fg, fontWeight: w.strong ? FontWeight.w600 : null),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }
    return AppLitRow(
      selected: w.selected,
      onTap: w.onTap,
      onMenu: w.onMenu,
      builder: (_, hover) {
        final fg = w.selected ? c.onRowActive : (w.strong ? c.textStrong : (hover ? c.text : c.textMuted));
        return Container(
          height: t.sizes.row,
          // What stands at the end is centred in a column as wide as a small button.
          padding: EdgeInsets.only(left: t.space.m, right: t.space.xs),
          child: Row(
            children: [
              Icon(
                w.icon,
                size: t.sizes.iconS,
                color: w.live ? c.success : (w.selected ? c.onRowActive.withValues(alpha: 0.7) : c.textMuted),
              ),
              SizedBox(width: t.space.s),
              Expanded(
                child: AppLine(
                  w.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.text.body.copyWith(color: fg, fontWeight: w.strong ? FontWeight.w600 : null),
                ),
              ),
              SizedBox(width: t.space.xs),
              if (w.trailing case final end?) _onChosen(context, end),
            ],
          ),
        );
      },
    );
  }
}

/// The "create" row in the server list: a dashed frame with an icon.
class AppAddRow extends StatelessWidget {
  const AppAddRow({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final box = CustomPaint(
      painter: _DashedPainter(c.borderStrong, t.radii.l),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Icon(icon, size: t.sizes.iconM, color: c.success),
      ),
    );
    if (AppStrip.of(context)) {
      return AppTooltip(
        message: label,
        byMouse: true,
        child: AppLitRow(
          onTap: onTap,
          builder: (_, _) => SizedBox(
            height: t.sizes.chat,
            child: Center(child: box),
          ),
        ),
      );
    }
    return AppLitRow(
      onTap: onTap,
      builder: (_, _) => SizedBox(
        height: t.sizes.chat,
        child: Row(
          children: [
            SizedBox(width: t.space.m),
            box,
            SizedBox(width: t.space.m),
            Expanded(
              child: AppLine(label, style: t.text.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedPainter extends CustomPainter {
  _DashedPainter(this.color, this.radius);

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(1), Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) => old.color != color || old.radius != radius;
}
