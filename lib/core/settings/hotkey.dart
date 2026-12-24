// A key combination chosen by the person and what holding it means.

import 'package:flutter/services.dart';

/// Works while the key is held, or a press turns it on and the next one off.
enum HotkeyMode { toggle, hold }

class Hotkey {
  const Hotkey({
    this.key,
    this.label = '',
    this.ctrl = false,
    this.alt = false,
    this.shift = false,
    this.mode = HotkeyMode.toggle,
  });

  /// Place of the key on the keyboard (USB HID), the same in any layout; `null`
  /// means no key is assigned.
  final int? key;

  /// What is written on the key.
  final String label;
  final bool ctrl;
  final bool alt;
  final bool shift;
  final HotkeyMode mode;

  bool get assigned => key != null;

  /// "Ctrl + Shift + P".
  String get text => [if (ctrl) 'Ctrl', if (alt) 'Alt', if (shift) 'Shift', label].join(' + ');

  static final _modifiers = {
    PhysicalKeyboardKey.controlLeft: 'Ctrl',
    PhysicalKeyboardKey.controlRight: 'Ctrl',
    PhysicalKeyboardKey.altLeft: 'Alt',
    PhysicalKeyboardKey.altRight: 'Alt',
    PhysicalKeyboardKey.shiftLeft: 'Shift',
    PhysicalKeyboardKey.shiftRight: 'Shift',
  };

  static bool isModifier(PhysicalKeyboardKey k) => _modifiers.containsKey(k);

  bool get _function => key! >= 0x0007003A && key! <= 0x00070045 || key! >= 0x00070068 && key! <= 0x00070073;

  /// Does not type anything, so it can work while a text field has the cursor
  /// and above other programs.
  bool get silent => ctrl || alt || _function || isModifier(PhysicalKeyboardKey(key!));

  /// The combination held when [e] came. The own flag of a modifier key does not
  /// count.
  static Hotkey of(KeyEvent e, HotkeyMode mode) {
    final k = HardwareKeyboard.instance;
    final own = _modifiers[e.physicalKey];
    return Hotkey(
      key: e.physicalKey.usbHidUsage,
      label: own ?? _labelOf(e),
      ctrl: own != 'Ctrl' && k.isControlPressed,
      alt: own != 'Alt' && k.isAltPressed,
      shift: own != 'Shift' && k.isShiftPressed,
      mode: mode,
    );
  }

  /// Letters and digits by their place: with another layout the same key would
  /// have another letter.
  static String _labelOf(KeyEvent e) {
    final id = e.physicalKey.usbHidUsage - 0x00070004;
    if (id >= 0 && id < 26) return String.fromCharCode(0x41 + id);
    if (id >= 26 && id < 36) return '${(id - 25) % 10}';
    if (e.physicalKey == PhysicalKeyboardKey.space) return 'Space';
    final label = e.logicalKey.keyLabel.trim();
    return label.isEmpty ? '#${e.physicalKey.usbHidUsage.toRadixString(16)}' : label;
  }

  /// The same keys (the mode may differ).
  bool sameKeys(Hotkey o) => assigned && key == o.key && ctrl == o.ctrl && alt == o.alt && shift == o.shift;

  Hotkey withMode(HotkeyMode m) => Hotkey(key: key, label: label, ctrl: ctrl, alt: alt, shift: shift, mode: m);

  String encode() => [key ?? '', '${ctrl ? 'c' : ''}${alt ? 'a' : ''}${shift ? 's' : ''}', mode.name, label].join(':');

  static Hotkey? decode(String raw) {
    final parts = raw.split(':');
    if (parts.length < 4) return null;
    final mode = HotkeyMode.values.where((m) => m.name == parts[2]).firstOrNull;
    if (mode == null) return null;
    final key = int.tryParse(parts[0]);
    if (key == null) return Hotkey(mode: mode);
    return Hotkey(
      key: key,
      label: parts.sublist(3).join(':'),
      ctrl: parts[1].contains('c'),
      alt: parts[1].contains('a'),
      shift: parts[1].contains('s'),
      mode: mode,
    );
  }
}
