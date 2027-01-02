import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/stickers_state.dart';

/// All emoji, the recent ones first: those typed or, for a reaction, those set as reactions.
class EmojiPicker extends ConsumerWidget {
  EmojiPicker({super.key, NotifierProvider<RecentEmoji, List<String>>? recent, required this.onPicked, this.lead})
    : recent = recent ?? recentEmojiProvider;

  final NotifierProvider<RecentEmoji, List<String>> recent;
  final ValueChanged<String> onPicked;

  /// Before the search, in one line with it.
  final Widget? lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    return AppEmojiPicker(
      lead: lead,
      searchHint: l.emojiSearch,
      recent: ref.watch(recent),
      recentTitle: l.stickerRecent,
      onPicked: (e) {
        ref.read(recent.notifier).use(e);
        onPicked(e);
      },
    );
  }
}
