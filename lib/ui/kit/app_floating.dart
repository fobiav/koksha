import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'app_drag_shield.dart';

/// Where the small window lies: offsets from the right and bottom edges and the
/// width.
typedef FloatingPlace = ({double right, double bottom, double width});

/// A small window above the app screen: moved by any place and resized by the
/// top left corner. Lies in a [Stack] that covers the whole screen.
class AppFloating extends StatefulWidget {
  const AppFloating({
    super.key,
    required this.place,
    required this.onPlace,
    required this.child,
    this.aspect,
    this.height,
    this.minWidth = 220,
    this.onDoubleTap,
  });

  final FloatingPlace place;

  /// The mouse was released: a new place.
  final ValueChanged<FloatingPlace> onPlace;

  /// Aspect ratio; `null` means height by content and a fixed size.
  final double? aspect;

  /// Known height (without [aspect]): the window stays completely on the screen
  /// and is not resized.
  final double? height;
  final double minWidth;
  final VoidCallback? onDoubleTap;
  final Widget child;

  @override
  State<AppFloating> createState() => _AppFloatingState();
}

class _AppFloatingState extends State<AppFloating> {
  FloatingPlace? _moving;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final aspect = widget.aspect;
      FloatingPlace fit(FloatingPlace p) {
        final width = p.width.clamp(widget.minWidth, (box.maxWidth - 20).clamp(widget.minWidth, double.infinity));
        final height = aspect == null ? (widget.height ?? 40.0) : width / aspect;
        return (
          right: p.right.clamp(
            0.0,
            (box.maxWidth - (aspect == null && widget.height == null ? 80 : width)).clamp(0.0, double.infinity),
          ),
          bottom: p.bottom.clamp(0.0, (box.maxHeight - height).clamp(0.0, double.infinity)),
          width: width.toDouble(),
        );
      }

      final at = fit(_moving ?? widget.place);
      // The mouse moves several times per frame: from the latest place, not from
      // the one on the screen.
      FloatingPlace now() => fit(_moving ?? widget.place);
      void end() {
        if (_moving != null) widget.onPlace(now());
        setState(() => _moving = null);
      }

      final body = AppDragShield(
        cursor: MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onDoubleTap: widget.onDoubleTap,
          onPanUpdate: (d) => setState(() {
            final p = now();
            _moving = fit((right: p.right - d.delta.dx, bottom: p.bottom - d.delta.dy, width: p.width));
          }),
          onPanEnd: (_) => end(),
          child: widget.child,
        ),
      );
      return Stack(
        children: [
          Positioned(
            right: at.right,
            bottom: at.bottom,
            width: aspect == null && widget.height == null ? null : at.width,
            height: aspect == null ? widget.height?.clamp(0, box.maxHeight).toDouble() : at.width / aspect,
            child: aspect == null
                ? body
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      body,
                      Positioned(
                        left: 0,
                        top: 0,
                        child: AppDragShield(
                          cursor: SystemMouseCursors.resizeUpLeftDownRight,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            dragStartBehavior: DragStartBehavior.down,
                            onPanUpdate: (d) => setState(() {
                              final p = now();
                              _moving = fit((right: p.right, bottom: p.bottom, width: p.width - d.delta.dx));
                            }),
                            onPanEnd: (_) => end(),
                            child: const SizedBox.square(dimension: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      );
    },
  );
}
