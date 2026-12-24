import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// A long press of a finger or a pen opens the menu that the right mouse
/// button opens. A mouse has that button, so holding its left one is only a
/// press that has not ended yet.
class AppLongPress extends StatelessWidget {
  const AppLongPress({super.key, required this.onMenu, required this.child});

  /// Gets the place of the press on the screen; `null`: no menu here.
  final ValueChanged<Offset>? onMenu;
  final Widget child;

  static const _devices = {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    gestures: {
      if (onMenu != null)
        LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
          () => LongPressGestureRecognizer(supportedDevices: _devices),
          (r) => r.onLongPressStart = (d) => onMenu!(d.globalPosition),
        ),
    },
    child: child,
  );
}
