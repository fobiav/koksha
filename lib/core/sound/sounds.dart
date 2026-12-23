// App sounds: message, joining and leaving a call, microphone click, incoming
// melody and ringing. Built in memory (WAV) from simple tones, there are no
// separate files. The callers decide what sounds and when.

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One tone: frequency, length and volume.
class Tone {
  const Tone(
    this.freq, {
    this.sec = 0.12,
    this.volume = 0.12,
    this.triangle = false,
    this.fadeOut = true,
    this.attack = 0.005,
  });

  final double freq;
  final double sec;
  final double volume;

  /// A soft click instead of a pure tone.
  final bool triangle;

  /// Fades to the end (otherwise even, like a dial tone).
  final bool fadeOut;

  /// How many seconds it takes to reach full volume: longer is softer.
  final double attack;
}

/// Short sounds.
enum AppSound {
  join([Tone(523), Tone(784)]),
  leave([Tone(784), Tone(523)]),
  message([Tone(880, sec: 0.09, volume: 0.08), Tone(1175, sec: 0.09, volume: 0.08)]),
  update([Tone(523, sec: 0.35, volume: 0.06, attack: 0.03), Tone(784, sec: 0.5, volume: 0.06, attack: 0.03)]),
  switchOn([Tone(600, sec: 0.06, volume: 0.08, triangle: true)]),
  switchOff([Tone(400, sec: 0.06, volume: 0.08, triangle: true)]);

  const AppSound(this.tones);

  final List<Tone> tones;
}

/// Sounds in a loop until turned off.
enum LoopSound {
  /// While waiting for an answer: three quiet rising notes and a pause.
  ringback([
    Tone(392, sec: 0.5, volume: 0.05, attack: 0.05),
    Tone(494, sec: 0.5, volume: 0.05, attack: 0.05),
    Tone(587, sec: 1.4, volume: 0.05, attack: 0.05),
  ], 5),

  /// Someone is calling me.
  ring([
    Tone(660, sec: 0.18, volume: 0.1),
    Tone(880, sec: 0.18, volume: 0.1),
    Tone(660, sec: 0.18, volume: 0.1),
    Tone(880, sec: 0.18, volume: 0.1),
  ], 2.2);

  const LoopSound(this.tones, this.period);

  final List<Tone> tones;
  final double period;
}

/// Sound player; a fake in tests.
abstract interface class SoundPlayer {
  void play(AppSound sound);
  void loop(LoopSound sound, bool on);
}

class AudioSoundPlayer implements SoundPlayer {
  final _players = <Object, AudioPlayer>{};

  @override
  void play(AppSound sound) => unawaited(_play(sound, tonesWav(sound.tones), ReleaseMode.stop));

  @override
  void loop(LoopSound sound, bool on) =>
      unawaited(on ? _play(sound, tonesWav(sound.tones, period: sound.period), ReleaseMode.loop) : _stop(sound));

  Future<void> _play(Object key, Uint8List wav, ReleaseMode mode) async {
    try {
      final p = _players.putIfAbsent(key, AudioPlayer.new);
      await p.stop();
      await p.setReleaseMode(mode);
      // It could have been turned off while being prepared.
      if (_players[key] == p) await p.play(BytesSource(wav, mimeType: 'audio/wav'));
    } catch (_) {
      // No output device: stay without sound.
    }
  }

  Future<void> _stop(Object key) async {
    try {
      await _players.remove(key)?.dispose();
    } catch (_) {
      // Already closed.
    }
  }
}

final soundPlayerProvider = Provider<SoundPlayer>((ref) => AudioSoundPlayer());

/// WAV (16 bit, mono) from tones in a row; each starts a little before the end
/// of the previous one. [period]: pad with silence to this length, s.
Uint8List tonesWav(List<Tone> tones, {int rate = 22050, double? period}) {
  var at = 0.0;
  final starts = <double>[];
  for (final t in tones) {
    starts.add(at);
    at += t.sec * 0.8;
  }
  final total = ((period ?? starts.last + tones.last.sec) * rate).round();
  final mix = Float64List(total);
  for (final (i, t) in tones.indexed) {
    final from = (starts[i] * rate).round();
    final count = (t.sec * rate).round();
    final attack = max(1, (t.attack * rate).round());
    final release = max(1, rate ~/ 200);
    for (var n = 0; n < count && from + n < total; n++) {
      final phase = t.freq * n / rate % 1;
      final wave = t.triangle ? 1 - 4 * (phase - 0.5).abs() : sin(2 * pi * phase);
      // Edges are smoothed to avoid clicks; fading goes down to one hundredth.
      final soft = min(1.0, min(n / attack, (count - n) / release));
      final fall = t.fadeOut ? pow(0.01, n / count) : 1;
      mix[from + n] += wave * t.volume * soft * fall;
    }
  }
  final data = ByteData(44 + total * 2);
  void str(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + total * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, total * 2, Endian.little);
  for (var i = 0; i < total; i++) {
    data.setInt16(44 + i * 2, (mix[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
