import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_long_press.dart';
import 'app_press_area.dart';
import 'app_tooltip.dart';

/// Something that is pressed: the light under the mouse, the cursor, the hint and the press in one,
/// over one area of the given shape. The light lies over [child], so it is seen on any background
/// and over pictures.
///
/// Without [onTap] nothing can be pressed: no light and the usual cursor.
class AppHover extends StatefulWidget {
  const AppHover({
    super.key,
    required this.child,
    required this.onTap,
    this.onTapUp,
    this.onMenu,
    this.tooltip,
    this.onHover,
    this.light = true,
    this.borderRadius,
    this.circle = false,
    this.padding = EdgeInsets.zero,
    this.tint,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Instead of [onTap], when the place of the press matters.
  final ValueChanged<Offset>? onTapUp;

  /// The right mouse button or a long press, at the point of the press.
  final ValueChanged<Offset>? onMenu;
  final String? tooltip;
  final ValueChanged<bool>? onHover;

  /// `false`: shows by itself that it can be pressed.
  final bool light;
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

  void _hover(bool on) {
    setState(() => _on = on);
    widget.onHover?.call(on);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final pressable = w.onTap != null || w.onTapUp != null;
    return AppPressArea(
      borderRadius: w.borderRadius,
      circle: w.circle,
      pressable: pressable,
      child: AppTooltip(
        message: w.tooltip,
        child: MouseRegion(
          cursor: pressable ? SystemMouseCursors.click : MouseCursor.defer,
          onEnter: (_) => _hover(true),
          onExit: (_) => _hover(false),
          child: Listener(
            onPointerDown: (e) => _press(e.kind == PointerDeviceKind.touch),
            onPointerUp: (_) => _press(false),
            onPointerCancel: (_) => _press(false),
            child: AppLongPress(
              onMenu: w.onMenu,
              child: GestureDetector(
                behavior: pressable || w.onMenu != null ? HitTestBehavior.opaque : null,
                onTap: w.onTap,
                onTapUp: w.onTapUp == null ? null : (d) => w.onTapUp!(d.globalPosition),
                onSecondaryTapUp: w.onMenu == null ? null : (d) => w.onMenu!(d.globalPosition),
                child: !w.light
                    ? w.child
                    : _Lit(
                        on: (_on || _pressed) && pressable,
                        borderRadius: w.borderRadius,
                        circle: w.circle,
                        padding: w.padding,
                        tint: w.tint,
                        child: w.child,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [child] with the light over it.
class _Lit extends StatelessWidget {
  const _Lit({
    required this.on,
    required this.child,
    required this.borderRadius,
    required this.circle,
    this.padding = EdgeInsets.zero,
    this.tint,
  });

  final bool on;
  final Widget child;
  final BorderRadius? borderRadius;
  final bool circle;
  final EdgeInsets padding;
  final Color? tint;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    fit: StackFit.passthrough,
    children: [
      child,
      Positioned(
        left: -padding.left,
        top: -padding.top,
        right: -padding.right,
        bottom: -padding.bottom,
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: on ? 1 : 0,
            duration: const Duration(milliseconds: 100),
            child: _Light(borderRadius: borderRadius, circle: circle, tint: tint),
          ),
        ),
      ),
    ],
  );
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

/// The same with a background ([color]), the wave of a press and the keyboard. The only wrapper of the
/// stock one: its own light is drawn under [child], where nobody sees it.
class AppInk extends StatefulWidget {
  const AppInk({
    super.key,
    required this.onTap,
    required this.child,
    this.tooltip,
    this.borderRadius,
    this.circle = false,
    this.tint,
    this.autofocus = false,
    this.onMenu,
    this.onHover,
    this.onHighlightChanged,
    this.light = true,
    this.color,
    this.side = BorderSide.none,
    this.elevation = 0,
    this.clipBehavior = Clip.none,
  });

  final VoidCallback? onTap;
  final Widget child;
  final String? tooltip;
  final BorderRadius? borderRadius;
  final bool circle;
  final Color? tint;
  final bool autofocus;

  /// The right mouse button or a long press, at the point of the press.
  final ValueChanged<Offset>? onMenu;
  final ValueChanged<bool>? onHover;
  final ValueChanged<bool>? onHighlightChanged;

  /// `false`: a picture or a video, seen as it is under the mouse too.
  final bool light;

  /// The background, of the shape of the button.
  final Color? color;
  final BorderSide side;
  final double elevation;
  final Clip clipBehavior;

  @override
  State<AppInk> createState() => _AppInkState();
}

class _AppInkState extends State<AppInk> {
  bool _on = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return AppPressArea(
      borderRadius: w.borderRadius,
      circle: w.circle,
      pressable: w.onTap != null,
      child: AppTooltip(
        message: w.tooltip,
        child: Material(
          type: w.color == null ? MaterialType.transparency : MaterialType.canvas,
          color: w.color,
          elevation: w.elevation,
          clipBehavior: w.clipBehavior,
          shape: w.circle
              ? CircleBorder(side: w.side)
              : RoundedRectangleBorder(borderRadius: w.borderRadius ?? BorderRadius.zero, side: w.side),
          child: AppLongPress(
            onMenu: w.onMenu,
            child: InkWell(
              borderRadius: w.borderRadius,
              customBorder: w.circle ? const CircleBorder() : null,
              hoverColor: const Color(0x00000000),
              highlightColor: w.tint?.withValues(alpha: 0.2),
              autofocus: w.autofocus,
              onTap: w.onTap,
              onSecondaryTapUp: w.onMenu == null ? null : (d) => w.onMenu!(d.globalPosition),
              onHover: (on) {
                setState(() => _on = on);
                w.onHover?.call(on);
              },
              onHighlightChanged: w.onHighlightChanged,
              child: !w.light
                  ? w.child
                  : _Lit(
                      on: _on && w.onTap != null,
                      borderRadius: w.borderRadius,
                      circle: w.circle,
                      tint: w.tint,
                      child: w.child,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
