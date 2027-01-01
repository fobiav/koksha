// Video inside the app: the core reads frames, `audioplayers` plays sound and
// keeps time. Any clip on Windows, video messages on Android; other clips are
// opened by the system player.

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/video.dart' as bridge;
import 'sound_track.dart';

export 'sound_track.dart' show SoundTrack;

/// A frame: BGRA and its time, ms.
typedef RawFrame = ({int width, int height, int ts, Uint8List bgra});

/// Reading frames (the core; a fake in tests).
abstract interface class FrameSource {
  int get width;
  int get height;
  int get durationMs;

  /// The next frame not earlier than [fromMs]; `null` when the clip has ended.
  Future<RawFrame?> next(int fromMs);
  Future<void> seek(int ms);
  void close();
}

abstract interface class VideoBackend {
  /// Any clip.
  bool get supported;

  /// Video messages: they are small.
  bool get notes;

  /// Frames no larger than [limit]: decoding more than is shown is pointless.
  Future<FrameSource?> frames(String path, ui.Size limit);

  /// `null`: the sound did not open, the clip plays silently.
  Future<SoundTrack?> sound(String path);

  /// Waits for the next screen refresh.
  Future<void> nextTick();
}

class CoreVideoBackend implements VideoBackend {
  const CoreVideoBackend();

  @override
  bool get supported => isWindows && bridge.videoSupported();

  @override
  bool get notes => supported || isAndroid;

  @override
  Future<FrameSource?> frames(String path, ui.Size limit) async {
    final r = await bridge.VideoReader.open(path: path, maxWidth: limit.width.ceil(), maxHeight: limit.height.ceil());
    return r == null ? null : _CoreFrames(r);
  }

  @override
  Future<SoundTrack?> sound(String path) async {
    var sound = path;
    if (isWindows) {
      // The player gets a file with sound alone: with the clip itself it may stand
      // still, waiting for somebody to take the picture.
      sound = '$path.sound.m4a';
      if (!File(sound).existsSync() && !await bridge.videoSound(path: path, to: sound)) return null;
    }
    try {
      return await openSoundTrack(sound);
    } catch (e) {
      appLog.error('video: sound did not open', e);
      return null;
    }
  }

  @override
  Future<void> nextTick() {
    final done = Completer<void>();
    SchedulerBinding.instance.scheduleFrameCallback((_) => done.complete());
    return done.future;
  }
}

class _CoreFrames implements FrameSource {
  _CoreFrames(this._r);

  final bridge.VideoReader _r;

  @override
  int get width => _r.width();
  @override
  int get height => _r.height();
  @override
  int get durationMs => _r.durationMs();

  @override
  Future<RawFrame?> next(int fromMs) async {
    final f = await _r.next(fromMs: fromMs);
    return f == null ? null : (width: f.width, height: f.height, ts: f.ts, bgra: f.bgra);
  }

  @override
  Future<void> seek(int ms) => _r.seek(ms: ms);

  @override
  void close() => _r.dispose();
}

final videoBackendProvider = Provider<VideoBackend>((ref) => const CoreVideoBackend());

/// An open clip.
class VideoPlayback extends ChangeNotifier {
  VideoPlayback._(this._backend, this._frames, this._volume);

  /// Open and show the first frame; `null` if the system cannot read it.
  static Future<VideoPlayback?> open(
    VideoBackend backend,
    String path, {
    ui.Size limit = const ui.Size(1280, 720),
    double volume = 1,
  }) async {
    final frames = await backend.frames(path, limit);
    if (frames == null) return null;
    final v = VideoPlayback._(backend, frames, volume);
    await v._show(0, v._generation);
    unawaited(v._openSound(path));
    return v;
  }

  /// Only the first frame and the length, for what may never be played.
  static Future<({ui.Image frame, Duration duration})?> look(VideoBackend backend, String path, ui.Size limit) async {
    final frames = await backend.frames(path, limit);
    if (frames == null) return null;
    try {
      final first = await frames.next(0);
      if (first == null) return null;
      return (frame: await _decode(first), duration: Duration(milliseconds: frames.durationMs));
    } finally {
      frames.close();
    }
  }

  /// The picture does not wait for the sound: it joins when it is ready.
  Future<void> _openSound(String path) async {
    SoundTrack? sound;
    try {
      sound = await _backend.sound(path);
    } catch (e) {
      appLog.error('video: no sound', e);
    }
    if (sound == null) return;
    if (_disposed) return sound.close();
    _sound = sound;
    _positions = sound.positions.listen(_correct);
    if (_volume != 1) await sound.setVolume(_volume);
    if (_speed != 1) await sound.setSpeed(_speed);
    if (position > Duration.zero) await sound.seek(position);
    if (_playing) await sound.play();
  }

  /// A frame may be shown this much earlier: it makes it to the screen refresh.
  static const _earlyMs = 8;

  final VideoBackend _backend;
  final FrameSource _frames;
  SoundTrack? _sound;
  StreamSubscription<Duration>? _positions;

  ui.Image? _image;
  ui.Image? get frame => _image;

  double get aspect => _frames.height == 0 ? 16 / 9 : _frames.width / _frames.height;
  int get width => _frames.width;
  int get height => _frames.height;
  Duration get duration => Duration(milliseconds: _frames.durationMs);

  bool _playing = false;
  bool get playing => _playing;

  double _volume;
  double get volume => _volume;

  double _speed = 1;

  final _ends = StreamController<void>.broadcast();

  /// Played to the end.
  Stream<void> get ends => _ends.stream;

  /// Time runs by the clock from [_from]; the sound corrects it.
  Duration _from = Duration.zero;
  final _clock = Stopwatch();
  Duration get position {
    final p = _from + _clock.elapsed * _speed;
    return p > duration && duration > Duration.zero ? duration : p;
  }

  /// Changes at every start, stop and seek: the previous display loop sees by
  /// it that it is no longer needed.
  int _generation = 0;
  bool _disposed = false;
  bool _ended = false;

  Duration? _heard;

  /// The time follows the sound only while the sound goes: if it stands still
  /// (no speakers, a broken track), the picture plays on by the clock.
  void _correct(Duration heard) {
    final before = _heard;
    _heard = heard;
    if (!_playing || before == null || heard <= before) return;
    final drift = (heard - position).inMilliseconds.abs();
    if (drift < 120 || drift > 5000) return;
    _from = heard;
    _clock.reset();
  }

  Future<void> toggle() => _playing ? pause() : play();

  Future<void> play() async {
    if (_playing || _disposed) return;
    if (_ended) await seek(Duration.zero);
    if (_disposed) return;
    _playing = true;
    final gen = ++_generation;
    _clock.start();
    notifyListeners();
    _sound?.play().ignore();
    unawaited(_run(gen));
  }

  Future<void> pause() async {
    if (!_playing) return;
    _generation++;
    _playing = false;
    _clock.stop();
    if (!_disposed) notifyListeners();
    await _sound?.pause();
  }

  Future<void> seek(Duration to) async {
    final gen = ++_generation;
    _ended = false;
    _from = to;
    _heard = null;
    _clock.reset();
    notifyListeners();
    _sound?.seek(to).ignore();
    await _frames.seek(to.inMilliseconds);
    if (gen != _generation || _disposed) return;
    if (_playing) {
      unawaited(_run(gen));
    } else {
      await _show(to.inMilliseconds, gen);
    }
  }

  void setVolume(double v) {
    _volume = v;
    _sound?.setVolume(v).ignore();
    notifyListeners();
  }

  /// One is the usual speed.
  void setSpeed(double v) {
    if (v == _speed) return;
    _from = position;
    _clock.reset();
    _speed = v;
    _sound?.setSpeed(v).ignore();
  }

  Future<void> _run(int gen) async {
    while (gen == _generation && !_disposed) {
      final f = await _frames.next(position.inMilliseconds);
      if (gen != _generation || _disposed) return;
      if (f == null) {
        _ended = true;
        await pause();
        if (!_disposed) _ends.add(null);
        return;
      }
      final image = await _decode(f);
      // Frames change together with the screen: by a timer they would stutter.
      while (gen == _generation && !_disposed && f.ts > position.inMilliseconds + _earlyMs) {
        await _backend.nextTick();
      }
      if (gen != _generation || _disposed) return image.dispose();
      _swap(image);
    }
  }

  Future<void> _show(int ms, int gen) async {
    final f = await _frames.next(ms);
    if (f == null || gen != _generation || _disposed) return;
    final image = await _decode(f);
    if (gen != _generation || _disposed) return image.dispose();
    _swap(image);
  }

  void _swap(ui.Image image) {
    final old = _image;
    _image = image;
    notifyListeners();
    // The previous frame may still be drawn in this tick.
    if (old != null) scheduleMicrotask(old.dispose);
  }

  static Future<ui.Image> _decode(RawFrame f) {
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(f.bgra, f.width, f.height, ui.PixelFormat.bgra8888, done.complete);
    return done.future;
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _clock.stop();
    _positions?.cancel();
    _sound?.close().ignore();
    _frames.close();
    _image?.dispose();
    _image = null;
    _ends.close().ignore();
    super.dispose();
  }
}

/// A clip for who plays sounds: the same buttons, the picture comes along.
class VideoTrack implements SoundTrack {
  VideoTrack(this.video) {
    video.addListener(_tell);
  }

  final VideoPlayback video;
  final _positions = StreamController<Duration>.broadcast();

  void _tell() => _positions.add(video.position);

  @override
  Stream<Duration> get positions => _positions.stream;
  @override
  Stream<Duration> get durations => Stream.value(video.duration);
  @override
  Stream<void> get ends => video.ends;
  @override
  Future<void> play() => video.play();
  @override
  Future<void> pause() => video.pause();
  @override
  Future<void> seek(Duration to) => video.seek(to);
  @override
  Future<void> setVolume(double v) async => video.setVolume(v);
  @override
  Future<void> setSpeed(double v) async => video.setSpeed(v);

  @override
  Future<void> close() async {
    video
      ..removeListener(_tell)
      ..dispose();
    await _positions.close();
  }
}
