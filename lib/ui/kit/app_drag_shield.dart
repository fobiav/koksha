import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Something dragged with the mouse: an edge, a slider, a small window. While
/// it is dragged the mouse runs ahead of it, so nothing else on the screen may
/// light up under the mouse and the cursor stays as it is here.
class AppDragShield extends StatefulWidget {
  const AppDragShield({super.key, required this.cursor, required this.child});

  final MouseCursor cursor;
  final Widget child;

  static int _count = 0;

  /// Whether something is dragged now.
  static bool get held => _count > 0;

  @override
  State<AppDragShield> createState() => _AppDragShieldState();
}

class _AppDragShieldState extends State<AppDragShield> {
  int? _pointer;
  OverlayEntry? _entry;

  void _down(PointerDownEvent e) {
    if (e.kind == PointerDeviceKind.mouse && e.buttons & kPrimaryButton != 0) _pointer = e.pointer;
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer || _entry != null) return;
    final entry = OverlayEntry(
      builder: (_) => MouseRegion(cursor: widget.cursor, child: const SizedBox.expand()),
    );
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    overlay.insert(entry);
    AppDragShield._count++;
    _entry = entry;
  }

  void _up([PointerEvent? e]) {
    if (e != null && e.pointer != _pointer) return;
    _pointer = null;
    final entry = _entry;
    if (entry == null) return;
    _entry = null;
    AppDragShield._count--;
    entry
      ..remove()
      ..dispose();
  }

  @override
  void dispose() {
    _up();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: MouseRegion(cursor: widget.cursor, child: widget.child),
  );
}

/// An edge that changes the size of something. The mouse stays exactly on it.
class AppResizeEdge extends StatelessWidget {
  const AppResizeEdge({super.key, required this.axis, required this.onDrag, required this.onEnd, this.child});

  /// The direction of the drag.
  final Axis axis;
  final ValueChanged<double> onDrag;
  final VoidCallback onEnd;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final across = axis == Axis.horizontal;
    void move(DragUpdateDetails d) => onDrag(d.primaryDelta!);
    void end([DragEndDetails? _]) => onEnd();
    return AppDragShield(
      cursor: across ? SystemMouseCursors.resizeColumn : SystemMouseCursors.resizeRow,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        // From the very press: otherwise the first pixels are lost and the edge
        // lags behind.
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragUpdate: across ? move : null,
        onHorizontalDragEnd: across ? end : null,
        onVerticalDragUpdate: across ? null : move,
        onVerticalDragEnd: across ? null : end,
        child: child,
      ),
    );
  }
}
