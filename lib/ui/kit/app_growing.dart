import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Something in the chat that opens and closes in one motion: 0 is closed, 1 is open. Everything
/// that changes with it (the size, the buttons, the row around) is laid out from this number, so
/// nothing moves by itself. With [reveal] the list goes along, so that what opens is in sight.
class AppOpening extends ImplicitlyAnimatedWidget {
  const AppOpening({super.key, required this.open, required this.builder, this.reveal = false})
    : super(duration: time, curve: motion);

  final bool open;
  final bool reveal;
  final Widget Function(BuildContext context, double open) builder;

  static const time = Duration(milliseconds: 260);
  static const Curve motion = Cubic(0.3, 0.7, 0.2, 1);

  @override
  AnimatedWidgetBaseState<AppOpening> createState() => _AppOpeningState();
}

class _AppOpeningState extends AnimatedWidgetBaseState<AppOpening> {
  Tween<double>? _open;

  /// How much of the way the list has gone along.
  double _gone = 0;

  @override
  void initState() {
    super.initState();
    controller.addListener(_follow);
  }

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _gone = 0;
    _open = visitor(_open, widget.open ? 1.0 : 0.0, (v) => Tween<double>(begin: v as double)) as Tween<double>?;
  }

  void _follow() {
    if (!widget.open || !widget.reveal || _gone >= 1) return;
    final now = animation.value, share = (now - _gone) / (1 - _gone);
    _gone = now;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bring(share);
    });
  }

  /// Moves the list by this share of what is out of sight.
  void _bring(double share) {
    final box = context.findRenderObject();
    final list = Scrollable.maybeOf(context)?.position;
    final view = RenderAbstractViewport.maybeOf(box);
    if (box == null || list == null || view == null) return;
    final first = view.getOffsetToReveal(box, 0).offset, last = view.getOffsetToReveal(box, 1).offset;
    final at = list.pixels;
    final goal = (at > first ? first : (at < last ? last : at)).clamp(list.minScrollExtent, list.maxScrollExtent);
    if ((goal - at).abs() > 0.5) list.jumpTo(at + (goal - at) * share.clamp(0, 1));
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    MediaQuery.disableAnimationsOf(context) ? (widget.open ? 1 : 0) : _open!.evaluate(animation).clamp(0.0, 1.0),
  );
}

/// The height of a list, for what in it has to be seen at once.
class AppListHeight extends StatelessWidget {
  const AppListHeight({super.key, required this.child});

  final Widget child;

  /// Without a list around, the height of the window.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Height>()?.height ?? MediaQuery.sizeOf(context).height;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, box) => _Height(box.maxHeight, child: child));
}

class _Height extends InheritedWidget {
  const _Height(this.height, {required super.child});

  final double height;

  @override
  bool updateShouldNotify(_Height old) => old.height != height;
}
