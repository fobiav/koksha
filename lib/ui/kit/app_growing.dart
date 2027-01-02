import 'package:material_ui/material_ui.dart';

/// A size that changes smoothly and fast: a clip that grows in its message when it plays. What has
/// become larger is then brought into sight, if the list has pushed a part of it out.
class AppGrowing extends StatelessWidget {
  const AppGrowing({super.key, required this.size, required this.builder, this.reveal = false});

  final double size;
  final Widget Function(BuildContext context, double size) builder;

  /// It is large now.
  final bool reveal;

  static const time = Duration(milliseconds: 200);

  static void _show(BuildContext context) {
    for (final policy in const [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(context, duration: time, alignmentPolicy: policy).ignore();
    }
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: size),
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : time,
    curve: Curves.easeOut,
    onEnd: reveal
        ? () {
            if (context.mounted) _show(context);
          }
        : null,
    builder: (context, size, _) => builder(context, size),
  );
}
