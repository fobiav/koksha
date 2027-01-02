// A voice message of a chat that is not sent yet: recorded, listened to, sent
// or deleted. The message field only shows what is here.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/log.dart';
import '../../../core/media/sound_focus.dart';
import '../../../core/media/sound_track.dart';
import '../../../core/voice_recorder.dart';
import '../../../ui/kit/kit.dart' show AppVoiceStage;

@immutable
class VoiceDraft {
  const VoiceDraft({
    required this.stage,
    this.length = Duration.zero,
    this.levels = const [],
    this.playing = false,
    this.position = Duration.zero,
  });

  final AppVoiceStage stage;
  final Duration length;

  /// How loud it was, ten times a second (0…1).
  final List<double> levels;

  /// Listened to before it is sent.
  final bool playing;
  final Duration position;

  VoiceDraft copyWith({
    AppVoiceStage? stage,
    Duration? length,
    List<double>? levels,
    bool? playing,
    Duration? position,
  }) => VoiceDraft(
    stage: stage ?? this.stage,
    length: length ?? this.length,
    levels: levels ?? this.levels,
    playing: playing ?? this.playing,
    position: position ?? this.position,
  );
}

/// Why nothing is recorded.
enum VoiceRefusal { denied, failed }

class VoiceDrafts extends Notifier<VoiceDraft?> {
  /// Grows with every recording: what was waiting for the former one sees by it that it is over.
  int _turn = 0;
  final _clock = Stopwatch();
  Future<bool>? _opening;

  /// The microphone is open.
  bool _running = false;
  StreamSubscription<double>? _levels;

  String? _path;
  SoundTrack? _track;
  final _heard = <StreamSubscription<void>>[];

  /// The system opens it with the first recording.
  late final VoiceRecorder _recorder = ref.read(voiceRecorderProvider);
  late SoundFocus _focus;

  @override
  VoiceDraft? build() {
    _focus = ref.watch(soundFocusProvider);
    ref.onDispose(_forget);
    return null;
  }

  /// Starts to record; what came in the way or `null`.
  Future<VoiceRefusal?> start(AppVoiceStage how, {required Future<String?> Function() microphone}) async {
    final turn = ++_turn;
    // It would be heard in the recording.
    _focus.hush();
    state = VoiceDraft(stage: how);
    _clock
      ..stop()
      ..reset();
    try {
      final opening = _opening = microphone().then((name) => _recorder.start(microphone: name));
      final allowed = await opening;
      if (!ref.mounted || turn != _turn) {
        // Given up while the system was asking for the microphone.
        if (allowed) await _recorder.cancel();
        return null;
      }
      if (!allowed) {
        state = null;
        return VoiceRefusal.denied;
      }
      _running = true;
      // Released already: [stop] is waiting for it.
      if (state?.stage == AppVoiceStage.ready) return null;
      _clock.start();
      _levels = _recorder.levels().listen((v) {
        final now = state;
        if (now == null) return;
        state = now.copyWith(length: _clock.elapsed, levels: [...now.levels, v]);
      });
      return null;
    } catch (e) {
      appLog.add('Voice message', '$e');
      if (!ref.mounted || turn != _turn) return null;
      state = null;
      return VoiceRefusal.failed;
    }
  }

  /// Goes on without being held.
  void free() => state = state?.copyWith(stage: AppVoiceStage.free);

  /// Ends the recording: it can be listened to.
  Future<void> stop() async {
    final turn = _turn;
    if (state == null || state!.stage == AppVoiceStage.ready) return;
    state = state!.copyWith(stage: AppVoiceStage.ready, length: _clock.elapsed);
    _clock.stop();
    _levels?.cancel().ignore();
    _levels = null;
    // Released before the microphone has opened.
    if (!await (_opening ?? Future.value(false)).catchError((Object _) => false)) return;
    _running = false;
    final path = await _recorder.stop();
    if (!ref.mounted || turn != _turn) return _delete(path);
    _path = path;
    if (path == null) state = null;
  }

  /// Nothing is left of it.
  void cancel() {
    if (state == null) return;
    _turn++;
    state = null;
    _forget();
  }

  /// The recorded file, to be sent: it is no longer here.
  Future<String?> take() async {
    await stop();
    final path = _path;
    _path = null;
    _turn++;
    state = null;
    _close();
    return path;
  }

  Future<void> toggle() async {
    final now = state, path = _path;
    if (now == null || path == null) return;
    if (now.playing) {
      state = now.copyWith(playing: false);
      return _track?.pause();
    }
    final turn = _turn;
    final again = now.position >= now.length;
    state = now.copyWith(playing: true, position: again ? Duration.zero : null);
    final track = _track ??= await _open(path);
    if (!ref.mounted || turn != _turn) return _close();
    if (again) await track.seek(Duration.zero);
    _focus.take(this, () {
      state = state?.copyWith(playing: false);
      track.pause().ignore();
    });
    await track.play();
  }

  Future<void> seek(Duration to) async {
    state = state?.copyWith(position: to);
    await _track?.seek(to);
  }

  Future<SoundTrack> _open(String path) async {
    final track = await ref.read(soundTrackProvider)(path);
    _heard
      ..add(track.positions.listen((at) => state = (state?.playing ?? false) ? state!.copyWith(position: at) : state))
      ..add(
        track.ends.listen((_) {
          _focus.leave(this);
          state = state?.copyWith(playing: false, position: Duration.zero);
        }),
      );
    if (state?.position case final at? when at > Duration.zero) await track.seek(at);
    return track;
  }

  void _close() {
    for (final s in _heard) {
      s.cancel();
    }
    _heard.clear();
    _focus.leave(this);
    _track?.close().ignore();
    _track = null;
  }

  void _forget() {
    _levels?.cancel();
    _levels = null;
    _close();
    if (_running) _recorder.cancel().ignore();
    _running = false;
    _delete(_path);
    _path = null;
  }

  static void _delete(String? path) {
    if (path != null) File(path).delete().ignore();
  }
}

final voiceDraftProvider = NotifierProvider.autoDispose.family<VoiceDrafts, VoiceDraft?, String>((_) => VoiceDrafts());
