// What extensions add to chats: panels over the list, notes under messages.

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
