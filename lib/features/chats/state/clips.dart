import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/calls/fullscreen.dart';
import '../../../core/media/sound_focus.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/web/web_page.dart';
import 'seen_places.dart';

/// A YouTube clip in a message.
typedef ClipItem = ({String roomId, String eventId, String videoId});

/// The clip that is open.
@immutable
class OpenClip {
  const OpenClip({
    required this.item,
    required this.inMain,
    this.player,
    this.shown = false,
    this.playing = false,
    this.corner = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
  });

  final ClipItem item;

  /// In the main window: only that one has a corner for it.
  final bool inMain;

  /// `null`: it is being opened.
  final ClipPlayer? player;

  /// The picture is there; until then the preview is seen.
  final bool shown;
  final bool playing;

  /// Put into the corner by the person.
  final bool corner;
  final Duration position;

  /// Zero: not known yet.
  final Duration duration;

  OpenClip copyWith({
    ClipPlayer? player,
    bool? shown,
    bool? playing,
    bool? corner,
    Duration? position,
    Duration? duration,
  }) => OpenClip(
    item: item,
    inMain: inMain,
    player: player ?? this.player,
    shown: shown ?? this.shown,
    playing: playing ?? this.playing,
    corner: corner ?? this.corner,
    position: position ?? this.position,
    duration: duration ?? this.duration,
  );
}

/// YouTube clips: one plays at a time, in one player that is kept ready for a
/// while after it and is prepared when the mouse comes to a clip.
class ClipController extends Notifier<OpenClip?> {
  /// How long a player nobody uses is kept: it takes memory.
  static const _keep = Duration(minutes: 1);

  /// The picture is shown by then even if the player says nothing: it may have
  /// its own question there.
  static const _patience = Duration(seconds: 5);

  Future<ClipPlayer?>? _opening;
  ClipPlayer? _player;
  StreamSubscription<ClipEvent>? _listening;
  Timer? _idle;
  Timer? _late;

  @override
  OpenClip? build() {
    ref.listen(settingsProvider.select((all) => all[playbackVolumeSetting.key]), (_, _) => _tune());
    ref.listen(clientProvider, (_, client) {
      if (client == null) close();
    });
    ref.onDispose(_letGo);
    return null;
  }

  /// The mouse is over a clip: it will start faster.
  Future<void> warm(String videoId) async {
    if (state != null) return;
    final player = await _ready();
    if (player == null || state != null) return;
    player.cue(videoId);
    _rest();
  }

  Future<void> play(ClipItem item, {required bool inMain}) async {
    if (state?.item == item) return;
    _idle?.cancel();
    _late?.cancel();
    final before = state?.player;
    state = OpenClip(item: item, inMain: inMain);
    if (before != null) before.stop();
    final player = await _ready();
    if (state?.item != item) return;
    if (player == null) return _toBrowser();
    ref.read(soundFocusProvider).take(this, pause);
    state = state!.copyWith(player: player);
    player.come();
    _tune();
    player.play(item.videoId);
    _late = Timer(_patience, () => state = state?.copyWith(shown: true));
  }

  void toggle() => state?.playing ?? false ? pause() : _resume();

  void _resume() {
    if (state == null) return;
    ref.read(soundFocusProvider).take(this, pause);
    state!.player?.resume();
  }

  void pause() => state?.player?.pause();

  void seek(Duration to) {
    state = state?.copyWith(position: to);
    state?.player?.seek(to);
  }

  void setCorner({required bool on}) => state = state?.copyWith(corner: on);

  void close() {
    if (state == null) return;
    _late?.cancel();
    state?.player?.stop();
    state = null;
    ref.read(soundFocusProvider).leave(this);
    final screen = ref.read(fullscreenStreamProvider.notifier);
    if (ref.read(fullscreenStreamProvider) == clipTarget) screen.set(null);
    _rest();
  }

  static void browse(String videoId) =>
      launchUrl(Uri.parse('https://www.youtube.com/watch?v=$videoId'), mode: LaunchMode.externalApplication).ignore();

  void _toBrowser() {
    final id = state?.item.videoId;
    close();
    if (id != null) browse(id);
  }

  void _tune() => _player?.setVolume(ref.read(settingsProvider.notifier).valueOf(playbackVolumeSetting));

  Future<ClipPlayer?> _ready() => _opening ??= _open();

  Future<ClipPlayer?> _open() async {
    ClipPlayer? player;
    try {
      player = await ref
          .read(clipBackendProvider)
          // YouTube does not show a clip without a page address.
          .open(referer: ref.read(clientProvider)?.serverUrl() ?? '');
    } catch (_) {
      // It opens in the browser.
    }
    if (!ref.mounted) {
      player?.close();
      return null;
    }
    _player = player;
    _listening = player?.events.listen(_heard);
    // Next time the window may be there to open it in.
    if (player == null) _opening = null;
    return player;
  }

  void _heard(ClipEvent e) {
    final now = state?.player == null ? null : state;
    switch (e.kind) {
      case ClipEventKind.gone || ClipEventKind.refused:
        // Not only this clip: the page itself may be broken.
        _letGo();
        if (now != null) e.kind == ClipEventKind.refused ? _toBrowser() : close();
      // Scrolls what the picture lies in, see `ClipPicture`.
      case ClipEventKind.wheel:
        break;
      case ClipEventKind.escape:
        if (ref.read(fullscreenStreamProvider) == clipTarget) ref.read(fullscreenStreamProvider.notifier).set(null);
      case ClipEventKind.ended:
        // What the player says about the one before does not count.
        if (now != null && now.shown) close();
      case ClipEventKind.playing || ClipEventKind.paused || ClipEventKind.waiting:
        if (now == null) return;
        final playing = e.kind == ClipEventKind.playing;
        final started = playing || now.shown;
        // Started with a press on the picture itself.
        if (playing && !now.playing) ref.read(soundFocusProvider).take(this, pause);
        state = now.copyWith(
          shown: started,
          playing: playing || (e.kind == ClipEventKind.waiting && now.playing),
          position: started ? Duration(milliseconds: e.atMs) : null,
          duration: e.ofMs > 0 ? Duration(milliseconds: e.ofMs) : null,
        );
    }
  }

  void _rest() {
    _idle?.cancel();
    _idle = Timer(_keep, _letGo);
  }

  void _letGo() {
    _idle?.cancel();
    _late?.cancel();
    _listening?.cancel();
    _listening = null;
    _player?.close();
    _player = null;
    _opening = null;
  }
}

final clipProvider = NotifierProvider<ClipController, OpenClip?>(ClipController.new);

/// Whether the clip is in the corner: put there or not seen in its chat.
final clipInCornerProvider = Provider<bool>((ref) {
  final now = ref.watch(clipProvider.select((c) => c == null ? null : (c.item, c.inMain, c.corner, c.shown)));
  if (now == null) return false;
  final (item, inMain, corner, shown) = now;
  if (!inMain || !shown || ref.watch(fullscreenStreamProvider) == clipTarget) return false;
  return corner || !ref.watch(seenPlacesProvider.select((s) => s.containsValue(item)));
});

/// The name and the channel of a clip.
final clipInfoProvider = FutureProvider.family<ClipInfo?, String>(
  (ref, id) => ref.watch(clipBackendProvider).info(id),
  retry: (_, _) => null,
);
