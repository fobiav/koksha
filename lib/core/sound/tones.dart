// A tiny synthesizer: app sounds are built in memory from notes, there are no
// separate files.

import 'dart:math';
import 'dart:typed_data';

/// Timbre of a note: frequencies of the overtones relative to the note, their
/// volume and how much faster than the note itself they fade.
enum Voice {
  sine([(1, 1, 1)]),

  /// A soft click instead of a pure tone.
  triangle([(1, 0.81, 1), (3, -0.09, 1), (5, 0.03, 1)]),

  /// An old game console.
  square([(1, 0.6, 1), (3, 0.2, 1), (5, 0.12, 1), (7, 0.08, 1)]),

  /// A small bell: the overtones are out of tune with the note.
  bell([(1, 0.5, 1), (2, 0.25, 1.4), (2.76, 0.18, 2), (5.4, 0.1, 3.2)]),

  /// Strings of a piano.
  piano([(1, 0.55, 1), (2, 0.24, 1.3), (3, 0.12, 1.7), (4, 0.07, 2.2), (5, 0.04, 2.8)]),

  /// A wooden bar: a short knock over the note.
  wood([(1, 0.8, 1), (4, 0.2, 5)]);

  const Voice(this.overtones);

  final List<(double, double, double)> overtones;
}

/// One note.
class Tone {
  const Tone(
    this.freq, {
    this.sec = 0.12,
    this.volume = 0.12,
    this.voice = Voice.sine,
    this.fadeOut = true,
    this.attack = 0.005,
    this.at,
    this.to,
    this.vibrato = 0,
  });

  final double freq;
  final double sec;
  final double volume;
  final Voice voice;

  /// Fades to the end (otherwise even, like a dial tone).
  final bool fadeOut;

  /// How many seconds it takes to reach full volume: longer is softer.
  final double attack;

  /// When it starts, s; `null`: a little before the end of the previous one.
  final double? at;

  /// The frequency it slides to by the end.
  final double? to;

  /// Trembling of the pitch: a share of the frequency, seven times a second.
  final double vibrato;
}

/// WAV (16 bit, mono) from notes. [period]: pad with silence to this length, s.
Uint8List tonesWav(List<Tone> tones, {int rate = 22050, double? period, double gain = 1}) {
  var next = 0.0;
  var end = 0.0;
  final starts = <double>[];
  for (final t in tones) {
    final at = t.at ?? next;
    starts.add(at);
    next = at + t.sec * 0.8;
    end = max(end, at + t.sec);
  }
  final total = ((period ?? end) * rate).round();
  final mix = Float64List(total);
  for (final (i, t) in tones.indexed) {
    _add(mix, t, (starts[i] * rate).round(), rate);
  }
  return _wav(mix, rate, gain);
}

void _add(Float64List mix, Tone t, int from, int rate) {
  final count = (t.sec * rate).round();
  final attack = max(1, (t.attack * rate).round());
  final release = max(1, rate ~/ 200);
  final slide = t.to == null ? 0.0 : log(t.to! / t.freq);
  var phase = 0.0;
  for (var n = 0; n < count && from + n < mix.length; n++) {
    final done = n / count;
    var wave = 0.0;
    var freq = t.freq * (slide == 0 ? 1 : exp(slide * done));
    if (t.vibrato > 0) freq *= 1 + t.vibrato * sin(2 * pi * 7 * n / rate);
    for (final (ratio, volume, fade) in t.voice.overtones) {
      // What the sample rate cannot carry would come out as another note.
      if (freq * ratio * 2 >= rate) continue;
      wave += sin(2 * pi * phase * ratio) * volume * (fade == 1 ? 1 : exp(-4.6 * done * (fade - 1)));
    }
    phase += freq / rate;
    // Edges are smoothed to avoid clicks; fading goes down to one hundredth.
    final soft = min(1.0, min(n / attack, (count - n) / release));
    mix[from + n] += wave * t.volume * soft * (t.fadeOut ? exp(-4.6 * done) : 1);
  }
}

Uint8List _wav(Float64List mix, int rate, double gain) {
  final size = mix.length * 2;
  final data = ByteData(44 + size);
  void str(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + size, Endian.little);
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
  data.setUint32(40, size, Endian.little);
  for (var i = 0; i < mix.length; i++) {
    data.setInt16(44 + i * 2, ((mix[i] * gain).clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
