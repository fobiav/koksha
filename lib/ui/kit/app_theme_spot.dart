import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A part of the app in the theme editor.
enum AppThemePart { accent, sidebar, panel, chat, bubbles, composer, members, menu, window, call, status, palette }

/// Which part to highlight now (its group is open in the theme editor).
abstract final class AppThemeSpots {
  static final current = ValueNotifier<AppThemePart?>(null);
  static Timer? _timer;

  static void flash(AppThemePart part) {
    current.value = part;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1500), clear);
  }

  static void clear() {
    _timer?.cancel();
    _timer = null;
    current.value = null;
  }
}

/// The place coloured by the group [part]: the theme editor outlines it.
class AppThemeSpot extends StatelessWidget {
  const AppThemeSpot(this.part, {super.key, required this.child});

  final AppThemePart part;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _SpotPainter(part, context.tokens.colors.warning, context.tokens.radii.l),
    child: child,
  );
}

class _SpotPainter extends CustomPainter {
  _SpotPainter(this.part, this.color, this.radius) : super(repaint: AppThemeSpots.current);

  final AppThemePart part;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (AppThemeSpots.current.value != part) return;
    final r = RRect.fromRectAndRadius((Offset.zero & size).deflate(1.5), Radius.circular(radius));
    canvas
      ..drawRRect(r, Paint()..color = color.withValues(alpha: 0.12))
      ..drawRRect(
        r,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
  }

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_SpotPainter old) => old.part != part || old.color != color;
}
