// What is offered over the message field while a word is typed: commands of extensions after "/",
// people and groups after "@".

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/extensions/extensions.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../contacts/ui/person_avatar.dart';

/// Asked anew for every list: people come and go.
final _mentionsProvider = FutureProvider.autoDispose.family<MentionList, String>(
  (ref, roomId) async =>
      await ref.watch(clientProvider)?.mentionList(roomId: roomId) ?? const MentionList(people: [], groups: []),
);

/// The word at the cursor that asks for a list: its sign, where it begins and what follows the sign.
typedef HintQuery = ({String sign, int at, String typed});

final _partOfWord = RegExp(r'[\p{L}\p{N}_]', unicode: true);

/// Longer than any name.
const _nameMax = 40;

HintQuery? hintQueryOf(TextEditingValue v) {
  final text = v.text;
  if (text.startsWith('/')) {
    return text.contains(RegExp(r'\s')) ? null : (sign: '/', at: 0, typed: text.substring(1));
  }
  final cursor = v.selection.isValid && v.selection.isCollapsed ? v.selection.end : -1;
  final at = cursor <= 0 ? -1 : text.lastIndexOf('@', cursor - 1);
  if (at < 0 || cursor - at > _nameMax || at > 0 && _partOfWord.hasMatch(text[at - 1])) return null;
  final typed = text.substring(at + 1, cursor);
  return typed.contains('\n') ? null : (sign: '@', at: at, typed: typed);
}

/// One row of the list and what it puts into the text.
typedef _Hint = ({String put, Widget? leading, String title, String? under, String? beside});

/// The list over [child]. One row is marked: the arrows move the mark, Enter or Tab puts it into the
/// field, Escape hides the list.
class ComposerHints extends ConsumerStatefulWidget {
  const ComposerHints({super.key, required this.roomId, required this.text, required this.child});

  final String roomId;
  final TextEditingController text;
  final Widget child;

  @override
  ConsumerState<ComposerHints> createState() => ComposerHintsState();
}

class ComposerHintsState extends ConsumerState<ComposerHints> {
  late HintQuery? _query = hintQueryOf(widget.text.value);
  int _marked = 0;

  /// Until something else is typed.
  bool _hidden = false;
  var _found = const <_Hint>[];
  final _row = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.text.addListener(_onText);
  }

  @override
  void didUpdateWidget(ComposerHints oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text == widget.text) return;
    oldWidget.text.removeListener(_onText);
    widget.text.addListener(_onText);
    _onText();
  }

  @override
  void dispose() {
    widget.text.removeListener(_onText);
    super.dispose();
  }

  void _onText() {
    final next = hintQueryOf(widget.text.value);
    if (next == _query) return;
    setState(() {
      _query = next;
      _marked = 0;
      _hidden = false;
    });
  }

  List<_Hint> _commands(String typed) => [
    for (final i in ref.watch(extensionsProvider).running)
      for (final c in i.commands)
        if (c.id.startsWith(typed))
          (put: '/${c.id}', leading: null, title: '${i.icon} /${c.id}'.trim(), under: c.title, beside: null),
  ];

  /// More would not be looked through: another letter finds them.
  static const _most = 30;

  List<_Hint> _mentions(BuildContext context, String typed) {
    final l = L10n.of(context);
    final c = context.tokens.colors;
    final list = ref.watch(_mentionsProvider(widget.roomId)).value;
    if (list == null) return const [];
    final begin = typed.toLowerCase();
    // Typed to the end, and the message goes on.
    if (begin.endsWith(' ') && list.people.any((p) => p.text.toLowerCase() == '@${begin.trim()}')) return const [];
    bool fits(String name) => name.startsWith(begin) || name.split(' ').any((w) => w.startsWith(begin));
    final people = [
      for (final p in list.people)
        if (fits(p.name.toLowerCase()) || fits(p.text.substring(1).toLowerCase())) p,
    ];
    return [
      for (final p in people.take(_most))
        (
          put: p.text,
          leading: PersonAvatar(address: p.address, name: p.name, size: 32, dot: false),
          title: p.name,
          under: null,
          beside: presenceText(ref.watch(presenceProvider(p.address)), l),
        ),
      for (final (name, note) in [
        for (final g in list.groups)
          switch (g) {
            MentionGroup.online => ('online', l.mentionOnline),
            MentionGroup.here => ('here', l.mentionHere),
            MentionGroup.everyone => ('everyone', l.mentionEveryone),
          },
      ])
        if (name.startsWith(begin))
          (
            put: '@$name',
            leading: AppAvatar(name: '@', seed: '', color: c.textFaint, size: 32),
            title: '@$name',
            under: null,
            beside: note,
          ),
    ];
  }

  void _pick(_Hint hint) {
    final q = _query;
    if (q == null) return;
    final text = widget.text.text;
    final after = text.substring(q.at + 1 + q.typed.length);
    final put = after.startsWith(' ') ? hint.put : '${hint.put} ';
    final cursor = q.at + hint.put.length + 1;
    widget.text.value = TextEditingValue(
      text: text.substring(0, q.at) + put + after,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }

  void _hide() => setState(() => _hidden = true);

  /// A key pressed in the field; `true`: it was for the list.
  bool onKey(KeyEvent e) {
    if (e is KeyUpEvent || _found.isEmpty) return false;
    final keys = HardwareKeyboard.instance;
    if (keys.isShiftPressed || keys.isControlPressed || keys.isAltPressed || keys.isMetaPressed) return false;
    final marked = _marked.clamp(0, _found.length - 1);
    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.arrowUp:
        final by = e.logicalKey == LogicalKeyboardKey.arrowDown ? 1 : -1;
        setState(() => _marked = (marked + by) % _found.length);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final row = _row.currentContext;
          if (row != null && row.mounted) unawaited(Scrollable.ensureVisible(row, alignment: 0.5));
        });
        return true;
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        // A command typed to the end: Enter runs it.
        if (e is! KeyDownEvent || widget.text.text == _found[marked].put) return false;
        _pick(_found[marked]);
        return true;
      case LogicalKeyboardKey.tab:
        _pick(_found[marked]);
        return true;
      case LogicalKeyboardKey.escape:
        _hide();
        return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    _found = switch (_query) {
      final q? when !_hidden => q.sign == '/' ? _commands(q.typed) : _mentions(context, q.typed),
      _ => const [],
    };
    return AppPopup(
      open: _found.isNotEmpty,
      onClose: _hide,
      side: t.touch ? 0 : -1,
      width: t.touch ? double.infinity : 340,
      height: null,
      tight: true,
      popup: (_) => _list(_found),
      child: widget.child,
    );
  }

  Widget _list(List<_Hint> found) {
    final marked = _marked.clamp(0, found.length);
    // A press in the list is not outside the field: the keyboard stays.
    return TextFieldTapRegion(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 280),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (n, h) in found.indexed)
                AppListTile(
                  key: n == marked ? _row : null,
                  dense: true,
                  selected: n == marked,
                  leading: h.leading,
                  title: h.title,
                  subtitle: h.under,
                  beside: h.beside == null ? null : AppText.caption(h.beside!, maxLines: 1),
                  onTap: () => _pick(h),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
