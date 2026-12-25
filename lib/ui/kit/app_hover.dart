import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Lights up under the mouse: everything that can be pressed does. The light
/// lies over [child], so it is seen on any background and over pictures.
///
/// [enabled]: nothing to press now, no light and the usual cursor.
class AppHover extends StatefulWidget {
  const AppHover({
    super.key,
    required this.child,
    this.enabled = true,
    this.borderRadius,
    this.circle = false,
    this.padding = EdgeInsets.zero,
    this.tint,
  });

  final Widget child;
  final bool enabled;
  final BorderRadius? borderRadius;
  final bool circle;

  /// How far the light goes beyond [child] (a line of text without its own
  /// margins). Takes no space.
  final EdgeInsets padding;

  /// `null`: the text colour of the theme.
  final Color? tint;

  @override
  State<AppHover> createState() => _AppHoverState();
}

class _AppHoverState extends State<AppHover> {
  bool _on = false;

  /// Under a finger.
  bool _pressed = false;

  void _press(bool on) {
    // What was pressed may already be gone when it is released.
    if (mounted && _pressed != on) setState(() => _pressed = on);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final on = (_on || _pressed) && w.enabled;
    return MouseRegion(
      cursor: w.enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _on = true),
      onExit: (_) => setState(() => _on = false),
      child: Listener(
        onPointerDown: (e) => _press(e.kind == PointerDeviceKind.touch),
        onPointerUp: (_) => _press(false),
        onPointerCancel: (_) => _press(false),
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.passthrough,
          children: [
            w.child,
            Positioned(
              left: -w.padding.left,
              top: -w.padding.top,
              right: -w.padding.right,
              bottom: -w.padding.bottom,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: on ? 1 : 0,
                  duration: const Duration(milliseconds: 100),
                  child: _Light(borderRadius: w.borderRadius, circle: w.circle, tint: w.tint),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Light extends StatelessWidget {
  const _Light({required this.borderRadius, required this.circle, required this.tint});

  final BorderRadius? borderRadius;
  final bool circle;
  final Color? tint;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: (tint ?? context.tokens.colors.textStrong).withValues(alpha: 0.09),
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : borderRadius,
    ),
  );
}

/// A pressable area with the light of [AppHover], the wave of a press and the
/// keyboard. The only wrapper of the stock one: its own light is drawn under
/// [child] and often under the background of a panel, where nobody sees it.
class AppInk extends StatelessWidget {
  const AppInk({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius,
    this.circle = false,
    this.tint,
    this.autofocus = false,
    this.onSecondaryTapUp,
    this.onHover,
    this.onHighlightChanged,
    this.light = true,
  });

  final VoidCallback? onTap;
  final Widget child;
  final BorderRadius? borderRadius;
  final bool circle;
  final Color? tint;
  final bool autofocus;
  final GestureTapUpCallback? onSecondaryTapUp;
  final ValueChanged<bool>? onHover;
  final ValueChanged<bool>? onHighlightChanged;

  /// `false`: a picture or a video, seen as it is under the mouse too.
  final bool light;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: borderRadius,
    customBorder: circle ? const CircleBorder() : null,
    hoverColor: const Color(0x00000000),
    highlightColor: tint?.withValues(alpha: 0.2),
    autofocus: autofocus,
    onTap: onTap,
    onSecondaryTapUp: onSecondaryTapUp,
    onHover: onHover,
    onHighlightChanged: onHighlightChanged,
    child: AppHover(
      enabled: onTap != null && light,
      borderRadius: borderRadius,
      circle: circle,
      tint: tint,
      child: child,
    ),
  );
}
