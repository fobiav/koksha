import 'dart:math';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_menu.dart';
import 'app_selection_bar.dart';
import 'app_spell.dart';
import 'capitals.dart';

/// A small button inside a field at its right edge (the date in a search).
class AppFieldAction extends StatelessWidget {
  const AppFieldAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  /// Something is chosen there.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Tooltip(
      message: tooltip,
      child: AppInk(
        onTap: onPressed,
        circle: true,
        child: Padding(
          padding: EdgeInsets.all(t.touch ? 9 : 5),
          child: Icon(icon, size: t.touch ? 20 : 17, color: active ? t.colors.accent : t.colors.textMuted),
        ),
      ),
    );
  }
}

/// A single-line input field with a caption and error text. `password: true`:
/// characters are hidden, with a "show" button on the right.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.error,
    this.onSubmitted,
    this.onChanged,
    this.enabled = true,
    this.autofocus = false,
    this.keyboardType,
    this.password = false,
    this.helper,
    this.focusNode,
    this.maxLines = 1,
    this.minLines,
    this.submitOnEnter = false,
    this.bare = false,
    this.round = false,
    this.fill,
    this.onKey,
    this.onPaste,
    this.selectionBar,
    this.maxLength,
    this.actions = const [],
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;

  /// Error text under the field; `null` if there is no error.
  final String? error;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final bool autofocus;
  final TextInputType? keyboardType;
  final bool password;

  /// A hint under the field (when there is no error).
  final String? helper;
  final FocusNode? focusNode;

  /// Lines before scrolling; `null` for no limit.
  final int? maxLines;
  final int? minLines;

  /// A multi-line field: Enter sends (`onSubmitted`), Shift+Enter starts a new
  /// line.
  final bool submitOnEnter;

  /// Without a frame and background, inside its own panel (the message field).
  final bool bare;

  /// Round edges: search.
  final bool round;

  /// Own field colour; `null` for the usual one.
  final Color? fill;

  /// Own key handling before the field itself.
  final KeyEventResult Function(KeyEvent e)? onKey;

  /// Own paste (Ctrl+V, Shift+Insert and "Paste" in the menu): files and
  /// pictures. `null` for ordinary text paste.
  final VoidCallback? onPaste;

  /// The panel above selected text (formatting).
  final Widget? selectionBar;

  /// No more characters can be typed.
  final int? maxLength;

  /// Buttons inside the field at the right edge.
  final List<Widget> actions;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _reveal = false;

  /// Own focus if none is given from outside: the field is found by it.
  late final FocusNode _ownFocus = FocusNode();
  FocusNode get _focus => widget.focusNode ?? _ownFocus;

  @override
  void dispose() {
    _ownFocus.dispose();
    super.dispose();
  }

  bool get _multiline => !widget.password && widget.maxLines != 1;

  static bool _isPaste(KeyEvent e) {
    final k = HardwareKeyboard.instance;
    final v = e.logicalKey == LogicalKeyboardKey.keyV || e.physicalKey == PhysicalKeyboardKey.keyV;
    if (v) return (k.isControlPressed || k.isMetaPressed) && !k.isAltPressed && !k.isShiftPressed;
    return e.logicalKey == LogicalKeyboardKey.insert && k.isShiftPressed;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (widget.onKey?.call(e) == KeyEventResult.handled) return KeyEventResult.handled;
    if (widget.onPaste case final paste? when e is KeyDownEvent && _isPaste(e)) {
      paste();
      return KeyEventResult.handled;
    }
    if (!widget.submitOnEnter) return KeyEventResult.ignored;
    final enter = e.logicalKey == LogicalKeyboardKey.enter || e.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (e is KeyDownEvent && enter && !HardwareKeyboard.instance.isShiftPressed) {
      widget.onSubmitted?.call(widget.controller?.text ?? '');
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _withBar(Widget field) => widget.selectionBar == null || widget.controller == null
      ? field
      : AppSelectionBar(controller: widget.controller!, focusNode: _focus, bar: widget.selectionBar!, child: field);

  /// Context menu: replacements for a misspelled word, cut, copy, paste, select
  /// all. On a phone it is the system one.
  Widget _menu(BuildContext context, EditableTextState field) {
    if (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
      return AdaptiveTextSelectionToolbar.editableText(editableTextState: field);
    }
    final l = L10n.of(context);
    final spell = AppSpell.of(this.context);
    final at = field.renderEditable.lastSecondaryTapDownPosition ?? field.contextMenuAnchors.primaryAnchor;
    final word = field.findSuggestionSpanAtCursorIndex(field.renderEditable.getPositionForPoint(at).offset);
    final value = field.textEditingValue;
    final selected = !value.selection.isCollapsed && !widget.password;
    void replace(String by) => field.userUpdateTextEditingValue(
      TextEditingValue(
        text: value.text.replaceRange(word!.range.start, word.range.end, by),
        selection: TextSelection.collapsed(offset: word.range.start + by.length),
      ),
      SelectionChangedCause.toolbar,
    );
    return AppMenuPanel<VoidCallback>(
      anchor: at,
      onPicked: (run) {
        field.hideToolbar();
        run();
      },
      items: [
        if (word != null && spell != null) ...[
          for (final s in word.suggestions) AppMenuItem(() => replace(s), s, icon: AppIcons.spelling),
          if (word.suggestions.isEmpty) AppMenuItem(() {}, l.spellNone, icon: AppIcons.spelling),
          AppMenuItem(
            () {
              spell.learn(value.text.substring(word.range.start, word.range.end));
              // Check again: the word is no longer a mistake.
              field.userUpdateTextEditingValue(value.copyWith(text: '${value.text} '), SelectionChangedCause.toolbar);
              field.userUpdateTextEditingValue(value, SelectionChangedCause.toolbar);
            },
            l.spellLearn,
            icon: AppIcons.add,
          ),
          const AppMenuItem.divider(),
        ],
        if (selected) ...[
          AppMenuItem(() => field.cutSelection(SelectionChangedCause.toolbar), l.fieldCut, icon: AppIcons.cut),
          AppMenuItem(() => field.copySelection(SelectionChangedCause.toolbar), l.msgCopy, icon: AppIcons.copy),
        ],
        AppMenuItem(
          widget.onPaste ?? () => field.pasteText(SelectionChangedCause.toolbar),
          l.fieldPaste,
          icon: AppIcons.paste,
        ),
        if (value.text.isNotEmpty)
          AppMenuItem(() => field.selectAll(SelectionChangedCause.keyboard), l.fieldSelectAll, icon: AppIcons.select),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final error = w.error;
    final t = context.tokens;
    final c = t.colors;
    final style = w.round ? t.text.muted.copyWith(color: c.text) : t.text.body;
    final (line, low) = _middleOf(context, style);
    // Beside buttons a field of one line is as tall as they are.
    final gap = w.bare ? max(4.0, (40 - line) / 2) : (w.round ? 7.0 : t.space.s + 2);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(w.round ? t.radii.pill : t.radii.s),
      borderSide: w.bare ? BorderSide.none : BorderSide(color: color, width: 2),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (w.label != null) ...[
          Text(capitals(context, w.label!), style: t.text.section),
          SizedBox(height: t.space.xs + 2),
        ],
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: _onKey,
          child: _withBar(
            TextField(
              controller: w.controller,
              focusNode: _focus,
              contextMenuBuilder: _menu,
              spellCheckConfiguration: _multiline ? AppSpell.of(context)?.configuration(c.danger) : null,
              maxLines: w.password ? 1 : w.maxLines,
              minLines: w.minLines,
              textInputAction: w.submitOnEnter ? TextInputAction.send : null,
              enabled: w.enabled,
              autofocus: w.autofocus,
              keyboardType: w.password ? TextInputType.visiblePassword : w.keyboardType,
              inputFormatters: [if (w.maxLength case final n?) LengthLimitingTextInputFormatter(n)],
              obscureText: w.password && !_reveal,
              enableSuggestions: !w.password,
              autocorrect: !w.password,
              onSubmitted: w.onSubmitted,
              onChanged: w.onChanged,
              style: style,
              cursorColor: c.accent,
              decoration: InputDecoration(
                isDense: true,
                // As tall as the buttons beside it on a computer too, where fields are lower.
                visualDensity: w.bare ? VisualDensity.standard : null,
                hintText: w.hint,
                suffixIcon: w.password
                    ? Tooltip(
                        message: L10n.of(context).fieldShowPassword,
                        child: AppInk(
                          onTap: () => setState(() => _reveal = !_reveal),
                          circle: true,
                          child: Icon(
                            _reveal ? AppIcons.hideOnline : AppIcons.showOnline,
                            size: 18,
                            color: c.textMuted,
                          ),
                        ),
                      )
                    : w.actions.isEmpty
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: Row(mainAxisSize: MainAxisSize.min, children: w.actions),
                      ),
                suffixIconConstraints: w.actions.isEmpty ? null : const BoxConstraints(),
                hintStyle: (w.round ? t.text.muted : t.text.body).copyWith(color: c.textFaint),
                filled: !w.bare,
                fillColor: w.fill ?? c.surfaceRaised,
                contentPadding: EdgeInsets.symmetric(horizontal: w.bare ? 6 : (w.round ? 14 : t.space.m))
                    .copyWith(top: gap - low, bottom: gap + low),
                border: border(w.fill ?? c.surfaceRaised),
                enabledBorder: border(error == null ? w.fill ?? c.surfaceRaised : c.danger),
                focusedBorder: border(error == null ? c.accent : c.danger),
                disabledBorder: border(w.fill ?? c.surfaceRaised),
              ),
            ),
          ),
        ),
        if (error != null) ...[
          SizedBox(height: t.space.xs),
          Text(error, style: t.text.caption.copyWith(color: c.danger)),
        ] else if (w.helper != null) ...[
          SizedBox(height: t.space.xs),
          Text(w.helper!, style: t.text.caption.copyWith(color: c.textMuted)),
        ],
      ],
    );
  }
}

/// The height of a line and how much lower than its middle the letters lie: it
/// differs from font to font.
(double, double) _middleOf(BuildContext context, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: 'x', style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final baseline = painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  // Between the middle of small letters and of capitals.
  final letters = baseline - MediaQuery.textScalerOf(context).scale(style.fontSize!) * 0.32;
  final result = (painter.height, (letters - painter.height / 2).clamp(-3.0, 3.0));
  painter.dispose();
  return result;
}
