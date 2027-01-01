import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/media/video.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/playback.dart';
import '../state/video_notes.dart';
import 'playback_bar.dart';
import 'voice_words.dart';

/// Whether an attachment is shown as a video message: where the app cannot play
/// it, it is a file like any other.
bool showsVideoNote(WidgetRef ref, Attachment a) => isVideoNote(a) && ref.read(videoBackendProvider).supported;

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

/// The place where a video message plays: while any of it is in sight, there is
/// nothing in the corner.
class VideoNotePlace extends ConsumerStatefulWidget {
  const VideoNotePlace({super.key, required this.item, required this.child});

  final PlaybackItem item;
  final Widget child;

  @override
  ConsumerState<VideoNotePlace> createState() => _VideoNotePlaceState();
}

class _VideoNotePlaceState extends ConsumerState<VideoNotePlace> {
  late final SeenVideoNotes _seen;
  ScrollPosition? _scroll;

  @override
  void initState() {
    super.initState();
    _seen = ref.read(seenVideoNotesProvider.notifier);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll == _scroll) return;
    _scroll?.removeListener(_look);
    _scroll = scroll?..addListener(_look);
  }

  @override
  void dispose() {
    _scroll?.removeListener(_look);
    final item = widget.item;
    // The tree is locked now.
    scheduleMicrotask(() => _seen.set(item, this, seen: false));
    super.dispose();
  }

  void _look() {
    if (!mounted || ref.read(playbackProvider)?.item != widget.item) return;
    final box = context.findRenderObject();
    final view = box == null ? null : RenderAbstractViewport.maybeOf(box);
    if (box is! RenderBox || view is! RenderBox || !box.attached) return;
    final around = view as RenderBox;
    final place = box.localToGlobal(Offset.zero, ancestor: around) & box.size;
    _seen.set(widget.item, this, seen: (Offset.zero & around.size).overlaps(place));
  }

  @override
  Widget build(BuildContext context) {
    // It may move without a scroll: with new messages and with the window.
    ref.watch(playbackProvider.select((p) => p?.item == widget.item ? p?.position.inSeconds : null));
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
    return widget.child;
  }
}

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        AppMenuArea(
          onMenu: onMenu,
          child: VideoNotePlace(
            item: item,
            child: VideoNoteSquare(
              item: item,
              side: t.touch ? 200 : 240,
              corner: corner,
              // At the left is the avatar.
              outside: const EdgeInsets.fromLTRB(0, 4, 12, 4),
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
    if (!covered && ref.watch(seenVideoNotesProvider.select((s) => s.containsValue(item)))) {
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
