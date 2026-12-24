// Video inside the app: the core reads frames, `audioplayers` plays sound and
// keeps time. Windows only so far; on other systems the system player opens the
// clip.

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/video.dart' as bridge;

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

/// Sound of the clip.
abstract interface class SoundTrack {
  Stream<Duration> get positions;
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration to);
  Future<void> setVolume(double v);
  Future<void> close();
}

abstract interface class VideoBackend {
  bool get supported;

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
  Future<FrameSource?> frames(String path, ui.Size limit) async {
    final r = await bridge.VideoReader.open(path: path, maxWidth: limit.width.ceil(), maxHeight: limit.height.ceil());
    return r == null ? null : _CoreFrames(r);
  }

  @override
  Future<SoundTrack?> sound(String path) async {
    // The player gets a file with sound alone: with the clip itself it may stand
    // still, waiting for somebody to take the picture.
    final sound = File('$path.sound.m4a');
    if (!sound.existsSync() && !await bridge.videoSound(path: path, to: sound.path)) return null;
    final p = AudioPlayer();
    try {
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setSourceDeviceFile(sound.path);
      return _PlayerSound(p);
    } catch (e) {
      appLog.error('video: sound did not open', e);
      await p.dispose();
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

class _PlayerSound implements SoundTrack {
  _PlayerSound(this._p);

  final AudioPlayer _p;

  @override
  Stream<Duration> get positions => _p.onPositionChanged;
  @override
  Future<void> play() => _p.resume();
  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> seek(Duration to) => _p.seek(to);
  @override
  Future<void> setVolume(double v) => _p.setVolume(v);
  @override
  Future<void> close() => _p.dispose();
}

final videoBackendProvider = Provider<VideoBackend>((ref) => const CoreVideoBackend());

/// An open clip. One plays at a time: a new one stops the previous.
class VideoPlayback extends ChangeNotifier {
  VideoPlayback._(this._backend, this._frames);

  /// Open and show the first frame; `null` if the system cannot read it.
  static Future<VideoPlayback?> open(
    VideoBackend backend,
    String path, {
    ui.Size limit = const ui.Size(1280, 720),
  }) async {
    final frames = await backend.frames(path, limit);
    if (frames == null) return null;
    final v = VideoPlayback._(backend, frames);
    await v._show(0, v._generation);
    unawaited(v._openSound(path));
    return v;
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
    if (position > Duration.zero) await sound.seek(position);
    if (_playing) await sound.play();
  }

  static VideoPlayback? _active;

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

  /// The next clip starts with the volume chosen last.
  static double _lastVolume = 1;

  double _volume = _lastVolume;
  double get volume => _volume;

  /// Time runs by the clock from [_from]; the sound corrects it.
  Duration _from = Duration.zero;
  final _clock = Stopwatch();
  Duration get position {
    final p = _from + _clock.elapsed;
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
    if (!identical(_active, this)) await _active?.pause();
    _active = this;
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
    _volume = _lastVolume = v;
    _sound?.setVolume(v).ignore();
    notifyListeners();
  }

  Future<void> _run(int gen) async {
    while (gen == _generation && !_disposed) {
      final f = await _frames.next(position.inMilliseconds);
      if (gen != _generation || _disposed) return;
      if (f == null) {
        _ended = true;
        await pause();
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
    if (identical(_active, this)) _active = null;
    _positions?.cancel();
    _sound?.close().ignore();
    _frames.close();
    _image?.dispose();
    super.dispose();
  }
}
