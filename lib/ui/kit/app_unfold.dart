import 'package:flutter/widgets.dart';

/// Appears by unfolding from its right edge, where the pressed button was.
class AppUnfold extends StatelessWidget {
  const AppUnfold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 180),
    curve: Curves.easeOutCubic,
    builder: (_, part, child) => ClipRect(clipper: _FromRight(part), child: child),
    child: child,
  );
}

class _FromRight extends CustomClipper<Rect> {
  const _FromRight(this.part);

  final double part;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(size.width * (1 - part), 0, size.width, size.height);

  @override
  bool shouldReclip(_FromRight old) => part != old.part;
}
