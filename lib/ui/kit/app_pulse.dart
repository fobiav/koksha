import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A spreading green ring around an avatar ("Call?").
class AppPulse extends StatefulWidget {
  const AppPulse({super.key, required this.child});

  final Widget child;

  @override
  State<AppPulse> createState() => _AppPulseState();
}

class _AppPulseState extends State<AppPulse> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.colors.success;
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) => Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            // scale: the pulse itself
            BoxShadow(
              color: color.withValues(alpha: 0.6 * (1 - _anim.value)),
              spreadRadius: 18 * _anim.value,
            ),
          ],
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// A blinking red dot: someone else is controlling the screen.
class AppBlinkDot extends StatefulWidget {
  const AppBlinkDot({super.key, this.size = 10});

  final double size;

  @override
  State<AppBlinkDot> createState() => _AppBlinkDotState();
}

class _AppBlinkDotState extends State<AppBlinkDot> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin: 1, end: 0.25).animate(_anim),
    child: SizedBox.square(
      dimension: widget.size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: context.tokens.colors.danger, shape: BoxShape.circle),
      ),
    ),
  );
}
