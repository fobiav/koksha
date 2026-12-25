// Formatting text in the message field: markup markers around the selection
// (spec 03 §3.4.1). Only the core parses markup (`client/markup.rs`), here
// markers are just inserted.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

enum TextFormat {
  bold('**', AppIcons.bold),
  italic('*', AppIcons.italic),
  underline('__', AppIcons.underline),
  strike('~~', AppIcons.strike),
  code('`', AppIcons.code),
  spoiler('||', AppIcons.spoiler);

  const TextFormat(this.marker, this.icon);

  final String marker;
  final IconData icon;

  String label(L10n l) => switch (this) {
    bold => l.fmtBold,
    italic => l.fmtItalic,
    underline => l.fmtUnderline,
    strike => l.fmtStrike,
    code => l.fmtCode,
    spoiler => l.fmtSpoiler,
  };

  /// A key combination (Ctrl, or ⌘ on macOS).
  SingleActivator get shortcut => switch (this) {
    bold => const SingleActivator(LogicalKeyboardKey.keyB, control: true),
    italic => const SingleActivator(LogicalKeyboardKey.keyI, control: true),
    underline => const SingleActivator(LogicalKeyboardKey.keyU, control: true),
    strike => const SingleActivator(LogicalKeyboardKey.keyX, control: true, shift: true),
    code => const SingleActivator(LogicalKeyboardKey.keyM, control: true, shift: true),
    spoiler => const SingleActivator(LogicalKeyboardKey.keyP, control: true, shift: true),
  };
}

/// Wrap the selection in a marker; if it is already wrapped in it, unwrap.
/// Without a selection does nothing.
void applyFormat(TextEditingController c, TextFormat f) {
  final sel = c.selection;
  if (!sel.isValid || sel.isCollapsed) return;
  final text = c.text;
  final m = f.marker;
  final start = sel.start;
  final end = sel.end;
  final wrapped =
      start >= m.length &&
      end + m.length <= text.length &&
      text.substring(start - m.length, start) == m &&
      text.substring(end, end + m.length) == m;
  if (wrapped) {
    c.value = TextEditingValue(
      text: text.replaceRange(end, end + m.length, '').replaceRange(start - m.length, start, ''),
      selection: TextSelection(baseOffset: start - m.length, extentOffset: end - m.length),
    );
    return;
  }
  c.value = TextEditingValue(
    text: text.replaceRange(end, end, m).replaceRange(start, start, m),
    selection: TextSelection(baseOffset: start + m.length, extentOffset: end + m.length),
  );
}

/// Formatting shortcuts for the field with [c].
Map<ShortcutActivator, VoidCallback> formatShortcuts(TextEditingController c) => {
  for (final f in TextFormat.values) f.shortcut: () => applyFormat(c, f),
};

/// Formatting buttons above the selected text.
class FormatBar extends StatelessWidget {
  const FormatBar(this.controller, {super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (final f in TextFormat.values)
          AppIconButton(icon: f.icon, tooltip: f.label(l), onPressed: () => applyFormat(controller, f)),
      ],
    );
  }
}
