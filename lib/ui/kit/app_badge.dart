import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Unread counter.
class AppBadge extends StatelessWidget {
  const AppBadge({super.key, required this.count, this.muted = false, this.inverted = false});

  final int count;
  final bool muted;

  /// On the selected row (filled with the accent): white with an accent number.
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bg = inverted ? t.colors.onAccent : (muted ? t.colors.textFaint : t.colors.accent);
    // Without a number, a dot ("marked as unread").
    if (count <= 0) {
      return Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      );
    }
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(t.radii.pill)),
      child: Text(
        count > 999 ? '999+' : '$count',
        textAlign: TextAlign.center,
        style: t.text.caption.copyWith(
          color: inverted ? t.colors.accent : t.colors.onAccent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// A number over the corner of a button; zero shows only the button.
class AppBadged extends StatelessWidget {
  const AppBadged({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      if (count > 0)
        Positioned(
          right: -2,
          top: -4,
          child: IgnorePointer(child: AppBadge(count: count)),
        ),
    ],
  );
}
