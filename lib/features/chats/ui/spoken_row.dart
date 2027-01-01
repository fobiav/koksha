import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/speech.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/playback.dart';
import '../state/video_notes.dart';
import 'attachment_view.dart';
import 'playback_bar.dart';
import 'playing_place.dart';
import 'video_note.dart';

/// A voice or a video message in the list of them: a press plays it, a video
/// opens large below its row while it plays.
class SpokenRow extends ConsumerStatefulWidget {
  const SpokenRow({super.key, required this.item, required this.ts});

  final PlaybackItem item;
  final int ts;

  @override
  ConsumerState<SpokenRow> createState() => _SpokenRowState();
}

class _SpokenRowState extends ConsumerState<SpokenRow> {
  static const _side = 320.0;
  static const _unfold = Duration(milliseconds: 200);

  /// The opened video comes into sight whole.
  void _show() => Future<void>.delayed(_unfold, () {
    if (!mounted) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 120),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    ).ignore();
  });

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final item = widget.item, a = item.attachment;
    final now = ref.watch(playbackProvider.select((p) => p?.item == item ? p : null));
    // Where a video message cannot be played it is a file.
    final playable = !item.video || showsVideoNote(ref, a);
    final look = item.video && playable ? ref.watch(videoNoteLookProvider(a)).value : null;
    final wave = item.video ? null : ref.watch(voiceWaveProvider(a)).value;
    final total = now?.duration ?? look?.duration ?? (wave == null ? null : Duration(milliseconds: wave.millis));
    final open = item.video && now?.video != null;
    ref.listen(playbackProvider.select((p) => p?.item == item && p?.video != null), (_, on) {
      if (on) _show();
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppListTile(
          dense: true,
          selected: now != null,
          leading: AppPlayMark(
            playing: now?.playing ?? false,
            busy: now?.opening ?? false,
            clip: item.video,
            picture: AppSquareVideo.frame(look?.frame),
          ),
          title: item.sender,
          subtitle: formatHappened(widget.ts, l),
          onTap: playable
              ? () => actPlayback(context, () => ref.read(playbackProvider.notifier).toggle(item))
              : () => openAttachment(context, ref, a),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              if (total != null)
                AppText.muted(now == null ? clockText(total) : '${clockText(now.position)} / ${clockText(total)}'),
              AppIconButton(
                icon: AppIcons.jump,
                tooltip: l.playbackOpen,
                onPressed: () => openPlayback(ref, item, context),
              ),
            ],
          ),
        ),
        if (!item.video && now != null && total != null && total > Duration.zero)
          AppProgress(value: now.position.inMilliseconds / total.inMilliseconds),
        AnimatedSize(
          duration: _unfold,
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: !open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: EdgeInsets.only(top: context.tokens.space.s, bottom: context.tokens.space.l),
                  child: Center(
                    child: PlayingPlace(
                      item: item,
                      beat: playbackBeat(ref, item),
                      child: LayoutBuilder(
                        builder: (_, box) => VideoNoteSquare(
                          item: item,
                          side: box.maxWidth - 24 < _side ? box.maxWidth - 24 : _side,
                          outside: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
