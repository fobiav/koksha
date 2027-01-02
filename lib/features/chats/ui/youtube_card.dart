import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/fullscreen.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/web/web_page.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/clips.dart';
import 'playing_place.dart';

AppClipControls _controls(WidgetRef ref, L10n l, OpenClip clip, {List<AppClipButton> buttons = const []}) {
  final player = ref.read(clipProvider.notifier);
  return AppClipControls(
    playing: clip.playing,
    position: clip.position,
    duration: clip.duration,
    volume: watchSetting(ref, playbackVolumeSetting) / 100,
    playTooltip: l.audioPlay,
    pauseTooltip: l.audioPause,
    volumeTooltip: l.videoSound,
    onToggle: player.toggle,
    onSeek: player.seek,
    onVolume: (v) => ref.read(settingsProvider.notifier).set(playbackVolumeSetting, v * 100),
    buttons: buttons,
  );
}

/// A YouTube clip in a message: a preview, plays in place on a press. Where
/// clips cannot be shown inside the app, it opens in the browser.
class YoutubeCard extends ConsumerStatefulWidget {
  const YoutubeCard({super.key, required this.item});

  final ClipItem item;

  @override
  ConsumerState<YoutubeCard> createState() => _YoutubeCardState();
}

class _YoutubeCardState extends ConsumerState<YoutubeCard> with AutomaticKeepAliveClientMixin {
  /// A separate window has no corner for the clip: there it lives in its message.
  @override
  bool get wantKeepAlive {
    final now = ref.read(clipProvider);
    return now != null && now.item == widget.item && !now.inMain;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    ref.listen(clipProvider.select((c) => c?.item), (_, _) => updateKeepAlive());
    final l = L10n.of(context);
    final t = context.tokens;
    final item = widget.item;
    final clip = ref.watch(clipProvider.select((c) => c?.item == item ? c : null));
    final info = ref.watch(clipInfoProvider(item.videoId)).value;
    final player = ref.read(clipProvider.notifier);
    final inCorner = clip != null && ref.watch(clipInCornerProvider);
    final full = clip != null && ref.watch(fullscreenStreamProvider) == clipTarget;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: t.space.xs),
      child: PlayingPlace(
        item: item,
        beat: clip?.position.inSeconds,
        child: AppClipCard(
          grown: clip != null && !clip.corner,
          preview: NetworkImage('https://i.ytimg.com/vi/${item.videoId}/hqdefault.jpg'),
          title: info?.title ?? 'YouTube',
          author: info == null ? 'youtube.com' : 'YouTube · ${info.author}',
          cover: clip == null
              ? AppClipCover.play
              : !clip.shown
              ? AppClipCover.busy
              : inCorner
              ? AppClipCover.corner
              : null,
          cornerLabel: l.clipInCorner,
          picture: clip?.player == null || inCorner || full
              ? null
              : ClipPicture(player: clip!.player!, shown: clip.shown),
          controls: clip == null || !clip.shown
              ? null
              : _controls(
                  ref,
                  l,
                  clip,
                  buttons: [
                    if (clip.inMain) ...[
                      (
                        icon: AppIcons.miniWindow,
                        tooltip: inCorner ? l.clipBack : l.clipToCorner,
                        onPressed: () => player.setCorner(on: !inCorner),
                        active: inCorner,
                      ),
                      (
                        icon: AppIcons.expand,
                        tooltip: l.videoExpand,
                        onPressed: () => ref.read(fullscreenStreamProvider.notifier).set(clipTarget),
                        active: false,
                      ),
                    ],
                  ],
                ),
          pressTooltip: clip == null ? l.audioPlay : '',
          onPress: () => clip == null
              ? unawaited(
                  player.play(
                    item,
                    inMain: View.of(context) == WidgetsBinding.instance.platformDispatcher.implicitView,
                  ),
                )
              : player.toggle(),
          openTooltip: l.youtubeOpen,
          onOpen: () {
            if (clip != null) player.close();
            ClipController.browse(item.videoId);
          },
          closeTooltip: l.close,
          onClose: clip == null ? null : player.close,
          onHover: clip == null ? () => unawaited(player.warm(item.videoId)) : null,
        ),
      ),
    );
  }
}

/// The clip that plays while its message is not seen.
class ClipCorner extends ConsumerWidget {
  const ClipCorner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(clipInCornerProvider)) return const SizedBox.shrink();
    final clip = ref.watch(clipProvider);
    if (clip?.player == null) return const SizedBox.shrink();
    final l = L10n.of(context);
    final player = ref.read(clipProvider.notifier);
    final item = clip!.item;
    return AppClipCorner(
      picture: ClipPicture(player: clip.player!, shown: true),
      controls: _controls(
        ref,
        l,
        clip,
        buttons: [
          (
            icon: AppIcons.back,
            tooltip: l.clipBack,
            onPressed: () {
              player.setCorner(on: false);
              ref.read(selectedRoomProvider.notifier).select(item.roomId);
              ref.read(jumpProvider(item.roomId).notifier).go(item.eventId);
            },
            active: false,
          ),
          (icon: AppIcons.close, tooltip: l.close, onPressed: player.close, active: false),
        ],
      ),
    );
  }
}

/// The clip over the whole screen, its buttons below.
class FullscreenClipView extends ConsumerWidget {
  const FullscreenClipView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clip = ref.watch(clipProvider);
    if (clip?.player == null) return const SizedBox.shrink();
    final l = L10n.of(context);
    return Column(
      children: [
        Expanded(
          child: ClipPicture(player: clip!.player!, shown: clip.shown),
        ),
        AppClipBar(
          _controls(
            ref,
            l,
            clip,
            buttons: [
              (
                icon: AppIcons.callCollapse,
                tooltip: l.callFullscreenExit,
                onPressed: () => ref.read(fullscreenStreamProvider.notifier).set(null),
                active: false,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
