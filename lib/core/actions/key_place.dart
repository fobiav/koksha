import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Ctrl and a key by its place on the keyboard: works in any layout, also in
/// ones without Latin letters.
class CtrlKey extends ShortcutActivator {
  const CtrlKey(this.key);

  final PhysicalKeyboardKey key;

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) =>
      event is KeyDownEvent &&
      event.physicalKey == key &&
      state.isControlPressed &&
      !state.isShiftPressed &&
      !state.isAltPressed &&
      !state.isMetaPressed;

  @override
  String debugDescribeKeys() => 'Ctrl + ${key.debugName}';
}
