import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_long_press.dart';
import 'middle.dart';

/// A server channel row: icon and name.
class AppChannelRow extends StatefulWidget {
  const AppChannelRow({
    super.key,
    required this.icon,
    required this.title,
    this.live = false,
    this.strong = false,
    this.selected = false,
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
  final Widget? trailing;
  final VoidCallback? onTap;
  final void Function(Offset position)? onMenu;

  @override
  State<AppChannelRow> createState() => _AppChannelRowState();
}

class _AppChannelRowState extends State<AppChannelRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final t = context.tokens;
    final c = t.colors;
    final fg = w.selected ? c.onRowActive : (w.strong ? c.textStrong : (_hover ? c.text : c.textMuted));
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AppLongPress(
        onMenu: w.onMenu,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: w.onTap,
          onSecondaryTapUp: w.onMenu == null ? null : (d) => w.onMenu!(d.globalPosition),
          child: Container(
            height: t.sizes.row,
            margin: EdgeInsets.symmetric(vertical: t.space.xxs),
            // What stands at the end is centred in a column as wide as a small button.
            padding: EdgeInsets.only(left: t.space.m, right: t.space.xs),
            decoration: BoxDecoration(
              color: w.selected ? c.rowActive : (_hover ? c.rowHover : c.rowHover.withValues(alpha: 0)),
              borderRadius: BorderRadius.circular(t.radii.m),
            ),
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
                ?w.trailing,
              ],
            ),
          ),
        ),
      ),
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
    return AppInk(
      borderRadius: BorderRadius.circular(t.radii.m),
      onTap: onTap,
      child: SizedBox(
        height: t.sizes.chat,
        child: Row(
          children: [
            SizedBox(width: t.space.m),
            CustomPaint(
              painter: _DashedPainter(c.borderStrong, t.radii.l),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(icon, size: t.sizes.iconM, color: c.success),
              ),
            ),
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
