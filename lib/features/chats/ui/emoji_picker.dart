import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/stickers_state.dart';

/// All emoji, the recent ones first. What is picked anywhere is recent everywhere.
class EmojiPicker extends ConsumerWidget {
  const EmojiPicker({super.key, required this.onPicked});

  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return AppEmojiPicker(
      searchHint: l.emojiSearch,
      recent: ref.watch(recentEmojiProvider),
      recentTitle: l.stickerRecent,
      onPicked: (e) {
        ref.read(recentEmojiProvider.notifier).use(e);
        onPicked(e);
      },
    );
  }
}
