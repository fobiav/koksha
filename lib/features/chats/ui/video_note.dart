import 'dart:math';
import 'dart:ui' show lerpDouble;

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

/// A video message in a chat. While it plays it is large, and its buttons are in a line above it;
/// its words are below.
class VideoNoteView extends ConsumerWidget {
  const VideoNoteView({
    super.key,
    required this.item,
    required this.fallback,
    this.corner,
    this.name,
    this.whole = false,
    this.onMenu,
  });

  final PlaybackItem item;
  final Widget? corner;

  /// Who sent it, in the line of the buttons.
  final Widget? name;

  /// Playing, it takes the whole width of the chat.
  final bool whole;
  final void Function(Offset at)? onMenu;

  /// Instead of a clip that cannot be read.
  final Widget fallback;

  static const _button = 36.0, _gap = 8.0;
  static const _outside = EdgeInsets.symmetric(vertical: 4);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(videoNoteLookProvider(item.attachment));
    if (look.hasError || (look.hasValue && look.value == null)) return fallback;
    final t = context.tokens;
    final words = voiceWords(context, ref, item.attachment);
    final playing = ref.watch(playbackProvider.select((p) => p?.item == item));
    // All of it is seen at once, with its buttons.
    final room = max(120.0, AppListHeight.of(context) - _button - _gap * 3);
    AppRoundButton round(IconData icon, String tooltip, VoidCallback? act, {Widget? glyph, bool on = false}) =>
        AppRoundButton(
          size: _button,
          icon: icon,
          glyph: glyph,
          tooltip: tooltip,
          tone: on ? AppRoundTone.accent : AppRoundTone.normal,
          onPressed: act,
        );
    final toText = round(
      AppIcons.mic,
      words.label,
      words.onPressed,
      glyph: const AppWordsGlyph(),
      on: words.text != null,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final small = min(min(t.touch ? 200.0 : 240.0, box.maxWidth - _button - _gap), room);
        final large = max(small, min(min(whole ? box.maxWidth : 400.0, box.maxWidth), room));
        return AppOpening(
          open: playing,
          reveal: true,
          builder: (context, open) {
            final side = lerpDouble(small, large, open)!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: side,
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: name),
                      ),
                      if (open > 0) ...[
                        const SizedBox(width: _gap),
                        _Coming(
                          open,
                          axis: Axis.vertical,
                          child: Row(
                            spacing: _gap,
                            children: [
                              toText,
                              round(AppIcons.close, L10n.of(context).close, ref.read(playbackProvider.notifier).close),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: _outside.top * open),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppMenuArea(
                      onMenu: onMenu,
                      child: PlayingPlace(
                        item: item,
                        beat: playbackBeat(ref, item),
                        child: VideoNoteSquare(item: item, side: side, corner: corner, outside: _outside),
                      ),
                    ),
                    if (open < 1)
                      _Coming(
                        1 - open,
                        axis: Axis.horizontal,
                        child: Padding(
                          padding: EdgeInsets.only(left: _gap, top: _outside.top),
                          child: toText,
                        ),
                      ),
                  ],
                ),
                if (words.any)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: SizedBox(
                      width: side,
                      child: AppBubble(mine: false, child: AppVoiceWordsText(words)),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Buttons that come and go with the size of the clip.
class _Coming extends StatelessWidget {
  const _Coming(this.here, {required this.axis, required this.child});

  final double here;
  final Axis axis;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: here < 0.5,
    child: Opacity(
      opacity: here,
      child: ClipRect(
        child: Align(
          widthFactor: axis == Axis.horizontal ? here : 1,
          heightFactor: axis == Axis.vertical ? here : 1,
          child: child,
        ),
      ),
    ),
  );
}

/// The video message that plays while its chat is not seen: small, in the
/// corner. A press goes back to the message.
class VideoNoteCorner extends ConsumerStatefulWidget {
  const VideoNoteCorner({super.key, required this.covered});

  /// Something lies over the chats.
  final bool covered;

  @override
  ConsumerState<VideoNoteCorner> createState() => _VideoNoteCornerState();
}

class _VideoNoteCornerState extends ConsumerState<VideoNoteCorner> {
  /// What has been playing for a frame: only then its place tells whether it is seen.
  PlaybackItem? _known;

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(playbackProvider.select((p) => p?.video == null ? null : (p!.item, p.video!)));
    if (now?.$1 != _known) {
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() => _known = now?.$1) : null);
      return const SizedBox.shrink();
    }
    if (now == null) return const SizedBox.shrink();
    final (item, video) = now;
    if (!widget.covered && ref.watch(seenPlacesProvider.select((s) => s.containsValue(item)))) {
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
