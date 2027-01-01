// Listening to voice messages and sound files of chats: one at a time, one
// after another, whatever is on the screen. The message and the bar at the top
// of the app only show what is here.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/log.dart';
import '../../../core/media/sound_track.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/storage/file_cache.dart';
import '../../../core/voice_recorder.dart';
import '../../../core/windows/windows.dart';
import 'chats_state.dart';

bool isAudio(Attachment a) =>
    a.mime.startsWith('audio/') || (a.mime == 'application/octet-stream' && a.name.toLowerCase().endsWith('.m4a'));

/// What can be listened to: an attachment of a message.
@immutable
class PlaybackItem {
  const PlaybackItem({required this.roomId, required this.eventId, required this.attachment, required this.sender});

  final String roomId;
  final String eventId;
  final Attachment attachment;

  /// The name of who sent it.
  final String sender;

  bool get voice => isVoiceName(attachment.name);

  @override
  bool operator ==(Object other) =>
      other is PlaybackItem && other.eventId == eventId && other.attachment.sha256 == attachment.sha256;

  @override
  int get hashCode => Object.hash(eventId, attachment.sha256);
}

@immutable
class Playback {
  const Playback({
    required this.item,
    this.playing = true,
    this.opening = false,
    this.position = Duration.zero,
    this.duration,
  });

  final PlaybackItem item;
  final bool playing;

  /// The file is being downloaded or opened.
  final bool opening;
  final Duration position;

  /// `null`: not known yet.
  final Duration? duration;

  Playback copyWith({bool? playing, bool? opening, Duration? position, Duration? duration}) => Playback(
    item: item,
    playing: playing ?? this.playing,
    opening: opening ?? this.opening,
    position: position ?? this.position,
    duration: duration ?? this.duration,
  );
}

class PlaybackController extends Notifier<Playback?> {
  SoundTrack? _track;
  final _listening = <StreamSubscription<void>>[];

  /// Grows with everything that is opened or closed: what was being opened
  /// before sees by it that it is not needed any more.
  int _turn = 0;

  /// The place in a file is shown in steps of this length.
  static const _step = Duration(milliseconds: 100);

  /// "Previous" begins the same one anew when more of it has been heard.
  static const _begun = Duration(seconds: 3);

  @override
  Playback? build() {
    // Another account: its chats are not here.
    ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.messageDeleted || u.kind == UpdateKind.roomDeleted, (u) {
      final now = state?.item;
      if (now == null || u.roomId != now.roomId) return;
      if (u.kind == UpdateKind.roomDeleted || (u.body?.split('\n').contains(now.eventId) ?? false)) close();
    });
    ref.listen(settingsProvider, (_, _) => _tune());
    ref.onDispose(_letGo);
    return null;
  }

  /// The button of a message: starts it, or stops and goes on.
  Future<void> toggle(PlaybackItem item) async {
    if (state?.item != item) return _open(item);
    await toggleCurrent();
  }

  Future<void> toggleCurrent() async => state?.playing ?? false ? pause() : _resume();

  Future<void> _resume() async {
    final now = state;
    if (now == null || now.playing) return;
    state = now.copyWith(playing: true);
    await _track?.play();
  }

  Future<void> pause() async {
    final now = state;
    if (now == null || !now.playing) return;
    state = now.copyWith(playing: false);
    await _track?.pause();
  }

  /// A place in a message; one that does not play yet starts from it.
  Future<void> seek(PlaybackItem item, Duration to) async {
    if (state?.item != item) return _open(item, from: to);
    state = state!.copyWith(position: to);
    await _track?.seek(to);
  }

  void close() {
    _letGo();
    state = null;
  }

  Future<void> next() async {
    final item = _beside(1);
    item == null ? close() : await _open(item);
  }

  Future<void> previous() async {
    final now = state;
    if (now == null) return;
    final item = now.position > _begun ? null : _beside(-1);
    item == null ? await seek(now.item, Duration.zero) : await _open(item);
  }

  /// The next one of the same chat: a voice message after a voice message, a
  /// sound file after a sound file.
  PlaybackItem? _beside(int by) {
    final now = state?.item;
    if (now == null) return null;
    final all = [
      for (final i in ref.read(timelineProvider(now.roomId)).value?.items ?? const <TimelineItem>[])
        if (i.kind == ItemKind.message && !isClosed(i))
          for (final a in i.attachments)
            if (isAudio(a) && isVoiceName(a.name) == now.voice)
              PlaybackItem(roomId: now.roomId, eventId: i.id, attachment: a, sender: i.senderName),
    ];
    final at = all.indexOf(now);
    return at < 0 ? null : all.elementAtOrNull(at + by < 0 ? all.length : at + by);
  }

  Future<void> _open(PlaybackItem item, {Duration from = Duration.zero}) async {
    _letGo();
    final turn = _turn;
    state = Playback(item: item, opening: true, position: from);
    try {
      final file = await ref.read(namedFileProvider)(item.attachment);
      if (turn != _turn) return;
      final track = await ref.read(soundTrackProvider)(file.path);
      if (turn != _turn) return await track.close();
      _track = track;
      _listening
        ..add(track.durations.listen((d) => state = state?.copyWith(duration: d)))
        ..add(
          track.positions.listen((d) {
            final now = state;
            if (now != null && now.playing && (d - now.position).abs() >= _step) state = now.copyWith(position: d);
          }),
        )
        ..add(track.ends.listen((_) => _ended()));
      _tune();
      // It may have been wound while it was opening.
      if (state!.position case final at when at > Duration.zero) await track.seek(at);
      if (turn != _turn) return;
      state = state!.copyWith(opening: false);
      if (state!.playing) await track.play();
    } catch (_) {
      if (turn != _turn) return;
      close();
      rethrow;
    }
  }

  Future<void> _ended() async {
    try {
      await next();
    } catch (e) {
      // Nobody pressed anything: the bar just goes.
      appLog.add('Playback', 'the next one did not open: $e');
    }
  }

  void _tune() {
    final track = _track, item = state?.item;
    if (track == null || item == null) return;
    final settings = ref.read(settingsProvider.notifier);
    track.setVolume(settings.valueOf(playbackVolumeSetting) / 100).ignore();
    // A song is not hurried.
    track.setSpeed(item.voice ? settings.valueOf(playbackSpeedSetting) : 1).ignore();
  }

  void _letGo() {
    _turn++;
    for (final s in _listening) {
      s.cancel();
    }
    _listening.clear();
    _track?.close().ignore();
    _track = null;
  }
}

final playbackProvider = NotifierProvider<PlaybackController, Playback?>(PlaybackController.new);

/// The bar of playback is in the title of the window, which the app draws
/// itself; otherwise it is under the header of a chat.
final playbackInTitleProvider = Provider<bool>((ref) => ref.watch(mainWindowFrameProvider) != null);
