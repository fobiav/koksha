// What extensions add to a chat: hints of commands and notes under messages.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/extensions/extensions.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Commands that begin like what is typed, above the message field.
class CommandHints extends ConsumerWidget {
  const CommandHints({super.key, required this.text});

  final TextEditingController text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final running = ref.watch(
      extensionsProvider.select(
        (s) => [
          for (final i in s.running)
            if (i.commands.isNotEmpty) i,
        ],
      ),
    );
    if (running.isEmpty) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: text,
      builder: (context, _) {
        final typed = text.text;
        if (!typed.startsWith('/') || typed.contains(RegExp(r'\s'))) return const SizedBox.shrink();
        final found = [
          for (final i in running)
            for (final c in i.commands)
              if ('/${c.id}'.startsWith(typed)) (i, c),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, c) in found.take(6))
              AppListTile(
                dense: true,
                title: '${i.icon} /${c.id}'.trim(),
                subtitle: c.title,
                onTap: () {
                  final next = '/${c.id} ';
                  text.value = TextEditingValue(
                    text: next,
                    selection: TextSelection.collapsed(offset: next.length),
                  );
                },
              ),
          ],
        );
      },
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
                size: 24,
                iconSize: 14,
                tooltip: l.extNoteClose,
                onPressed: () => ref.read(extensionsProvider.notifier).closeNote(n.key, message),
              ),
            ],
          ),
      ],
    );
  }
}
