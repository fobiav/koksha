import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/playback.dart';

/// What is playing, for the title bar and for [PlaybackBar]; `null`: nothing.
/// [screen] gives a place inside the window: the title bar is above all screens.
AppPlaybackData? playbackData(WidgetRef ref, L10n l, {required BuildContext? Function() screen}) {
  final now = ref.watch(playbackProvider);
  if (now == null) return null;
  final player = ref.read(playbackProvider.notifier);
  final settings = ref.read(settingsProvider.notifier);
  final item = now.item;
  final speed = watchSetting(ref, playbackSpeedSetting);

  Future<void> act(Future<void> Function() what) async {
    try {
      await what();
    } catch (e) {
      if (screen() case final context? when context.mounted) showError(context, e);
    }
  }

  return AppPlaybackData(
    title: item.spoken ? item.sender : item.attachment.name,
    // A phone has no room for the long one.
    kind: !item.spoken
        ? item.sender
        : item.video
        ? l.videoNote
        : ref.watch(playbackInTitleProvider)
        ? l.voiceMessage
        : l.playbackVoice,
    playing: now.playing,
    opening: now.opening,
    position: now.position,
    duration: now.duration,
    volume: watchSetting(ref, playbackVolumeSetting) / 100,
    speed: item.spoken ? playbackSpeedSetting.options.firstWhere((o) => o.value == speed).label(l) : null,
    labels: (
      play: l.audioPlay,
      pause: l.audioPause,
      previous: l.playbackPrevious,
      next: l.playbackNext,
      speed: l.playbackSpeed,
      volume: l.videoSound,
      open: l.playbackOpen,
      close: l.close,
    ),
    onToggle: () => act(player.toggleCurrent),
    onPrevious: () => act(player.previous),
    onNext: () => act(player.next),
    onSeek: (to) => act(() => player.seek(item, to)),
    onSpeed: () {
      final all = playbackSpeedSetting.options;
      final at = all.indexWhere((o) => o.value == speed);
      settings.set(playbackSpeedSetting, all[(at + 1) % all.length].value);
    },
    onVolume: (v) => settings.set(playbackVolumeSetting, v * 100),
    onOpen: () => openPlayback(ref, item, screen()),
    onClose: player.close,
  );
}

/// Something asked of the player: a file that does not open is told about.
Future<void> actPlayback(BuildContext context, Future<void> Function() what) async {
  try {
    await what();
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Goes to the message that plays; [context] is a place inside the window.
void openPlayback(WidgetRef ref, PlaybackItem item, BuildContext? context) {
  // Settings or another window of the app may lie over the chat.
  if (context != null && context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  ref.read(selectedRoomProvider.notifier).select(item.roomId);
  ref.read(jumpProvider(item.roomId).notifier).go(item.eventId);
}

/// Under the header of a chat and of the list of chats, where the window has no
/// title bar of the app.
class PlaybackBar extends ConsumerWidget {
  const PlaybackBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(playbackInTitleProvider)) return const SizedBox.shrink();
    final data = playbackData(ref, L10n.of(context), screen: () => context);
    return data == null ? const SizedBox.shrink() : AppPlaybackBar(data);
  }
}
