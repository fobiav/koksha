// What extensions add to chats: panels over the list, hints of commands, notes under messages.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/extensions/extensions.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Small panels of extensions (the weather) over the chats and servers.
class ExtensionPanels extends ConsumerWidget {
  const ExtensionPanels({super.key});

  /// More would push the chats away.
  static const _most = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final panels = ref.watch(extensionsProvider.select((s) => s.asking ? null : s.panels));
    if (panels == null || panels.isEmpty || AppStrip.of(context)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Column(
        spacing: 8,
        children: [
          for (final e in panels.entries.take(_most))
            AppInfoPanel(
              icon: e.value.icon,
              title: e.value.title,
              text: e.value.text,
              side: e.value.side,
              cells: e.value.cells,
              // Always seen whose it is.
              tooltip: L10n.of(context).extWindowOf(ref.read(extensionsProvider).item(e.key)?.name ?? e.key),
              onTap: e.value.press == null
                  ? null
                  : () => ref.read(extensionsProvider.notifier).ui(e.key, e.value.press, const []),
            ),
        ],
      ),
    );
  }
}

/// Commands that begin like what is typed, above the message field. One of them is marked: the
/// arrows move the mark, Enter or Tab puts the command into the field, Escape hides the list.
class CommandHints extends ConsumerStatefulWidget {
  const CommandHints({super.key, required this.text});

  final TextEditingController text;

  @override
  ConsumerState<CommandHints> createState() => CommandHintsState();
}

class CommandHintsState extends ConsumerState<CommandHints> {
  int _marked = 0;
  late String _typed = widget.text.text;

  /// Hidden until something else is typed.
  bool _hidden = false;
  final _row = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.text.addListener(_onText);
  }

  @override
  void didUpdateWidget(CommandHints oldWidget) {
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
    // The cursor moves too, that is nothing new.
    if (widget.text.text == _typed) return;
    setState(() {
      _typed = widget.text.text;
      _marked = 0;
      _hidden = false;
    });
  }

  List<(ExtensionItem, ExtensionEntry)> _found(Iterable<ExtensionItem> running) =>
      _hidden || !_typed.startsWith('/') || _typed.contains(RegExp(r'\s'))
      ? const []
      : [
          for (final i in running)
            for (final c in i.commands)
              if ('/${c.id}'.startsWith(_typed)) (i, c),
        ];

  void _pick(ExtensionEntry c) {
    final next = '/${c.id} ';
    widget.text.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  /// A key pressed in the field; `true`: it was for the list.
  bool onKey(KeyEvent e) {
    if (e is KeyUpEvent) return false;
    final keys = HardwareKeyboard.instance;
    if (keys.isShiftPressed || keys.isControlPressed || keys.isAltPressed || keys.isMetaPressed) return false;
    final found = _found(ref.read(extensionsProvider).running);
    if (found.isEmpty) return false;
    final marked = _marked.clamp(0, found.length - 1);
    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.arrowUp:
        final by = e.logicalKey == LogicalKeyboardKey.arrowDown ? 1 : -1;
        setState(() => _marked = (marked + by) % found.length);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final row = _row.currentContext;
          if (row != null && row.mounted) unawaited(Scrollable.ensureVisible(row, alignment: 0.5));
        });
        return true;
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        // Typed to the end: Enter runs it.
        if (e is! KeyDownEvent || _typed == '/${found[marked].$2.id}') return false;
        _pick(found[marked].$2);
        return true;
      case LogicalKeyboardKey.tab:
        _pick(found[marked].$2);
        return true;
      case LogicalKeyboardKey.escape:
        setState(() => _hidden = true);
        return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final running = ref.watch(
      extensionsProvider.select(
        (s) => [
          for (final i in s.running)
            if (i.commands.isNotEmpty) i,
        ],
      ),
    );
    final found = _found(running);
    if (found.isEmpty) return const SizedBox.shrink();
    final marked = _marked.clamp(0, found.length - 1);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 280),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (n, (i, c)) in found.indexed)
              AppListTile(
                key: n == marked ? _row : null,
                dense: true,
                selected: n == marked,
                title: '${i.icon} /${c.id}'.trim(),
                subtitle: c.title,
                onTap: () => _pick(c),
              ),
          ],
        ),
      ),
    );
  }
}

/// Notes of extensions about a message; only this device sees them.
class ExtensionNotes extends ConsumerWidget {
  const ExtensionNotes(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(extensionsProvider.select((s) => s.asking ? null : s.notes[message]));
    if (notes == null) return const SizedBox.shrink();
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final n in notes.entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: AppBubbleQuote(
                  title: ref.watch(extensionsProvider.select((s) => s.item(n.key)?.name)) ?? '',
                  text: n.value,
                  lines: 40,
                ),
              ),
              AppIconButton(
                icon: AppIcons.close,
                size: AppIconSize.small,
                tooltip: l.extNoteClose,
                onPressed: () => ref.read(extensionsProvider.notifier).closeNote(n.key, message),
              ),
            ],
          ),
      ],
    );
  }
}
