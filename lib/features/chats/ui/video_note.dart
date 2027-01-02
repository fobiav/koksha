import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/media/video.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/playback.dart';
import '../state/seen_places.dart';
import '../state/video_notes.dart';
import 'playback_bar.dart';
import 'playing_place.dart';
import 'voice_words.dart';

/// Whether an attachment is shown as a video message: where the app cannot play
/// it, it is a file like any other.
bool showsVideoNote(WidgetRef ref, Attachment a) => isVideoNote(a) && ref.read(videoBackendProvider).notes;

/// The square of a video message: its first frame, and the clip while it plays.
class VideoNoteSquare extends ConsumerWidget {
  const VideoNoteSquare({
    super.key,
    required this.item,
    required this.side,
    this.corner,
    this.outside = EdgeInsets.zero,
  });

  final PlaybackItem item;
  final double side;

  /// At the right on the picture.
  final Widget? corner;
  final EdgeInsets outside;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final player = ref.read(playbackProvider.notifier);
    final look = ref.watch(videoNoteLookProvider(item.attachment)).value;
    final now = ref.watch(playbackProvider.select((p) => p?.item == item ? (p!.playing, p.opening, p.video) : null));
    final (playing, opening, video) = now ?? (false, false, null);

    Widget square() {
      final total = video?.duration ?? look?.duration ?? Duration.zero;
      final at = video?.position ?? Duration.zero;
      return AppSquareVideo(
        side: side,
        picture: AppSquareVideo.frame(video?.frame ?? look?.frame),
        playing: playing,
        busy: opening || (look == null && video == null),
        progress: video == null || total == Duration.zero ? null : at.inMicroseconds / total.inMicroseconds,
        tooltip: playing ? l.audioPause : l.audioPlay,
        outside: outside,
        onToggle: () => actPlayback(context, () => player.toggle(item)),
        onSeek: video == null ? null : (v) => actPlayback(context, () => player.seek(item, total * v)),
        start: total == Duration.zero
            ? null
            : AppPicturePill.text(video == null ? clockText(total) : '${clockText(at)} / ${clockText(total)}'),
        end: corner == null ? null : AppPicturePill(child: corner!),
      );
    }

    return video == null ? square() : ListenableBuilder(listenable: video, builder: (_, _) => square());
  }
}

/// The second that plays of [item], `null` if it does not: for [PlayingPlace].
Object? playbackBeat(WidgetRef ref, PlaybackItem item) =>
    ref.watch(playbackProvider.select((p) => p?.item == item ? p?.position.inSeconds : null));

/// A video message in a chat, its words below.
class VideoNoteView extends ConsumerWidget {
  const VideoNoteView({super.key, required this.item, required this.fallback, this.corner, this.onMenu});

  final PlaybackItem item;
  final Widget? corner;
  final void Function(Offset at)? onMenu;

  /// Instead of a clip that cannot be read.
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(videoNoteLookProvider(item.attachment));
    if (look.hasError || (look.hasValue && look.value == null)) return fallback;
    final t = context.tokens;
    final words = voiceWords(context, ref, item.attachment);
    final open = ref.watch(playbackProvider.select((p) => p?.item == item));
    final small = t.touch ? 200.0 : 240.0, large = t.touch ? 310.0 : 400.0;
    // At the left is the avatar.
    const outside = EdgeInsets.fromLTRB(0, 4, 12, 4);
    const close = 36.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        AppMenuArea(
          onMenu: onMenu,
          child: PlayingPlace(
            item: item,
            beat: playbackBeat(ref, item),
            child: LayoutBuilder(
              builder: (context, box) {
                // The whole of it and its button fit in the chat.
                final most = min(
                  box.maxWidth - outside.horizontal - close,
                  MediaQuery.sizeOf(context).height * 0.6,
                ).clamp(small, large);
                return AppGrowing(
                  size: open ? most : small,
                  reveal: open,
                  builder: (_, side) => Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VideoNoteSquare(item: item, side: side, corner: corner, outside: outside),
                      if (open)
                        Padding(
                          padding: EdgeInsets.only(top: outside.top),
                          child: AppRoundButton(
                            size: close,
                            icon: AppIcons.close,
                            tooltip: L10n.of(context).close,
                            onPressed: ref.read(playbackProvider.notifier).close,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        AppVoiceWordsButton(words),
        if (words.any)
          SizedBox(
            width: t.touch ? 240 : 280,
            child: AppBubble(mine: false, child: AppVoiceWordsText(words)),
          ),
      ],
    );
  }
}

/// The video message that plays while its chat is not seen: small, in the
/// corner. A press goes back to the message.
class VideoNoteCorner extends ConsumerWidget {
  const VideoNoteCorner({super.key, required this.covered});

  /// Something lies over the chats.
  final bool covered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(playbackProvider.select((p) => p?.video == null ? null : (p!.item, p.video!)));
    if (now == null) return const SizedBox.shrink();
    final (item, video) = now;
    if (!covered && ref.watch(seenPlacesProvider.select((s) => s.containsValue(item)))) {
      return const SizedBox.shrink();
    }
    final t = context.tokens;
    return AppTooltip(
      message: L10n.of(context).playbackOpen,
      child: ListenableBuilder(
        listenable: video,
        builder: (_, _) => MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => openPlayback(ref, item, context),
            child: AppSquareVideo(
              side: t.touch ? 104 : 200,
              corner: t.radii.l,
              picture: AppSquareVideo.frame(video.frame),
              progress: video.duration == Duration.zero
                  ? null
                  : video.position.inMicroseconds / video.duration.inMicroseconds,
            ),
          ),
        ),
      ),
    );
  }
}
