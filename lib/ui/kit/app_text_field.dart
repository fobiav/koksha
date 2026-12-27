import 'dart:math';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_frame.dart';
import 'app_hover.dart';
import 'app_icon.dart';
import 'app_menu.dart';
import 'app_selection_bar.dart';
import 'app_spell.dart';
import 'capitals.dart';
import 'middle.dart';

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
    // As far from the edges of the field on every side, and its corner follows that of the field.
    final size = t.sizes.row - 2 * t.space.xs;
    final radius = BorderRadius.circular(t.touch ? size / 2 : t.radii.inside(t.radii.m, t.space.xs));
    return AppInk(
      tooltip: tooltip,
      onTap: onPressed,
      borderRadius: radius,
      child: SizedBox.square(
        dimension: size,
        child: Icon(icon, size: t.sizes.iconS, color: active ? t.colors.accent : t.colors.textMuted),
      ),
    );
  }
}

/// A single-line input field with a caption and error text. `password: true`:
/// characters are hidden, with a "show" button on the right. `search: true`: a
/// magnifier on the left and a cross on the right once there is something to erase.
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
    this.search = false,
    this.eraser = true,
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

  final bool search;

  /// `false`: a search with a cross of its own beside the field.
  final bool eraser;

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

  /// A search without a controller from outside: the cross has to erase it.
  TextEditingController? _ownText;
  TextEditingController? get _text =>
      widget.controller ?? (widget.search ? _ownText ??= TextEditingController() : null);

  void _clear() {
    _text?.clear();
    widget.onChanged?.call('');
  }

  /// Own focus if none is given from outside: the field is found by it.
  late final FocusNode _ownFocus = FocusNode();
  FocusNode get _focus => widget.focusNode ?? _ownFocus;

  @override
  void dispose() {
    _ownFocus.dispose();
    _ownText?.dispose();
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
    final style = t.text.body;
    // A field of one line is as tall as the buttons beside it, with the letters in its middle.
    final (:line, :above, :below) = middleOf(context, style);
    final half = max(w.bare ? t.sizes.tool : t.sizes.row, line + 2 * t.space.xs) / 2;
    final actions = [
      if (w.password)
        AppFieldAction(
          icon: _reveal ? AppIcons.hideOnline : AppIcons.showOnline,
          tooltip: L10n.of(context).fieldShowPassword,
          onPressed: () => setState(() => _reveal = !_reveal),
        ),
      if (w.search && w.eraser)
        ListenableBuilder(
          listenable: _text!,
          builder: (context, _) => _text!.text.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: EdgeInsets.only(right: w.actions.isEmpty ? 0 : t.space.xs),
                  child: AppFieldAction(icon: AppIcons.close, tooltip: L10n.of(context).fieldClear, onPressed: _clear),
                ),
        ),
      for (final (i, a) in w.actions.indexed) ...[if (i > 0) SizedBox(width: t.space.xs), a],
    ];
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(t.touch ? half : t.radii.m),
      borderSide: w.bare ? BorderSide.none : BorderSide(color: color, width: 2),
    );
    final dashed = w.search && !w.bare && error == null ? t.decor.frames[AppFramePlace.search] : null;
    final still = dashed == null
        ? border(w.fill ?? c.surfaceRaised)
        : dashed.dash == null
        ? border(dashed.line!)
        : AppDashedInputBorder(
            borderRadius: BorderRadius.circular(t.touch ? half : t.radii.m),
            borderSide: BorderSide(color: dashed.dash!, width: dashed.width),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (w.label != null) ...[
          AppLine(capitals(context, w.label!), style: t.text.section),
          SizedBox(height: t.space.s),
        ],
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: _onKey,
          child: _withBar(
            TextField(
              controller: _text,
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
                // Otherwise fields are lower on a computer.
                visualDensity: VisualDensity.standard,
                hintText: w.hint,
                hintMaxLines: 1,
                prefixIcon: w.search
                    ? Padding(
                        padding: EdgeInsets.only(left: t.space.m, right: t.space.s),
                        child: Icon(AppIcons.search, size: t.sizes.iconS, color: c.textMuted),
                      )
                    : null,
                prefixIconConstraints: const BoxConstraints(),
                suffixIcon: actions.isEmpty
                    ? null
                    : Padding(
                        padding: EdgeInsets.only(right: t.space.xs),
                        child: Row(mainAxisSize: MainAxisSize.min, children: actions),
                      ),
                suffixIconConstraints: const BoxConstraints(),
                hintStyle: style.copyWith(color: c.textFaint),
                filled: !w.bare,
                fillColor: w.fill ?? c.surfaceRaised,
                contentPadding: EdgeInsets.only(
                  left: w.search ? 0 : (w.bare ? t.space.xs : t.space.m),
                  right: actions.isEmpty ? (w.bare ? t.space.xs : t.space.m) : t.space.xs,
                  top: half - above,
                  bottom: half - below,
                ),
                border: border(w.fill ?? c.surfaceRaised),
                enabledBorder: error == null ? still : border(c.danger),
                focusedBorder: border(error == null ? c.accent : c.danger),
                disabledBorder: border(w.fill ?? c.surfaceRaised),
              ),
            ),
          ),
        ),
        if (error != null) ...[
          SizedBox(height: t.space.xs),
          AppLine(error, style: t.text.caption.copyWith(color: c.danger)),
        ] else if (w.helper != null) ...[
          SizedBox(height: t.space.xs),
          AppLine(w.helper!, style: t.text.caption.copyWith(color: c.textMuted)),
        ],
      ],
    );
  }
}
