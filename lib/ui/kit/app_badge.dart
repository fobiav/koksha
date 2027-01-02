import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_press_area.dart';
import 'middle.dart';

/// Unread counter.
class AppBadge extends StatelessWidget {
  const AppBadge({super.key, required this.count, this.muted = false, this.inverted = false}) : called = false;

  /// "@": the reader is called in something unread.
  const AppBadge.called({super.key, this.inverted = false}) : count = 0, muted = false, called = true;

  final bool called;
  final int count;
  final bool muted;

  /// On the selected row (filled with the accent): white with an accent number.
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bg = inverted ? t.colors.onAccent : (muted ? t.colors.textFaint : t.colors.accent);
    // Without a number, a dot ("marked as unread").
    if (count <= 0 && !called) {
      return AppCrisp(
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        ),
      );
    }
    final height = MediaQuery.textScalerOf(context).scale(20).roundToDouble();
    // One digit: a circle.
    return AppCrisp(
      child: Container(
        height: height,
        constraints: BoxConstraints(minWidth: height),
        padding: EdgeInsets.symmetric(horizontal: count < 10 ? 0 : t.space.s),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(t.radii.pill)),
        child: Center(
          widthFactor: 1,
          child: AppCentredText(
            called ? '@' : (count > 99 ? '99+' : '$count'),
            style: t.text.caption.copyWith(
              color: inverted ? t.colors.accent : t.colors.onAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// A number over the corner of a button or an avatar; zero shows only the button.
class AppBadged extends StatelessWidget {
  const AppBadged({
    super.key,
    required this.count,
    required this.child,
    this.muted = false,
    this.marked = false,
    this.called = false,
  });

  final int count;
  final bool muted;

  /// A dot when there is no number.
  final bool marked;

  /// "@" in place of the number.
  final bool called;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      if (count > 0 || marked || called)
        Positioned(
          right: -2,
          top: -4,
          child: IgnorePointer(
            child: called ? const AppBadge.called() : AppBadge(count: count, muted: muted),
          ),
        ),
    ],
  );
}
