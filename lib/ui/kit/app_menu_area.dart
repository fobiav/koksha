import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// A part of the screen with a context menu: the right mouse button opens it, and so does a long
/// press of a finger or a pen. A mouse has that button, so holding its left one is only a press that
/// has not ended yet.
///
/// Areas may lie in one another (a picture in a message): only the innermost one opens its menu.
class AppMenuArea extends StatefulWidget {
  const AppMenuArea({super.key, required this.onMenu, this.onHold, required this.child});

  /// Gets the place of the press on the screen; `null`: no menu here.
  final ValueChanged<Offset>? onMenu;

  /// What a long press does when it is not the menu.
  final VoidCallback? onHold;
  final Widget child;

  static const _devices = {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };

  @override
  State<AppMenuArea> createState() => _AppMenuAreaState();
}

class _AppMenuAreaState extends State<AppMenuArea> {
  /// The press that already belongs to an area: the innermost one hears of it first.
  static int? _taken;

  Offset? _from;

  // Listened to directly: as a gesture, selectable text inside would take it.
  void _down(PointerDownEvent e) {
    if (e.buttons != kSecondaryButton || _taken == e.pointer) return;
    _taken = e.pointer;
    _from = e.position;
  }

  void _up(PointerUpEvent e) {
    final from = _from;
    _from = null;
    if (from != null && (e.position - from).distance <= kTouchSlop) widget.onMenu?.call(e.position);
  }

  @override
  Widget build(BuildContext context) {
    final menu = widget.onMenu, hold = widget.onHold;
    return Listener(
      // The gaps between the parts of the child belong to the area too.
      behavior: HitTestBehavior.translucent,
      onPointerDown: menu == null ? null : _down,
      onPointerUp: _up,
      onPointerCancel: (_) => _from = null,
      child: RawGestureDetector(
        gestures: {
          if (menu != null || hold != null)
            LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(supportedDevices: AppMenuArea._devices),
              (r) => r.onLongPressStart = (d) => hold != null ? hold() : menu!(d.globalPosition),
            ),
        },
        child: widget.child,
      ),
    );
  }
}
