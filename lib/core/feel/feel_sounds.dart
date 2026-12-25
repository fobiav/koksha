// Sounds of `AppFeel`: blows and tunes made on the spot, see `rust/src/synth`.

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/feel/feel_spec.dart';
import '../rust/bridge/api/synth.dart';

export '../rust/bridge/api/synth.dart' show SynthKind, SynthPiece, SynthWave;

/// The synthesizer of the core; a fake in tests.
class Synth {
  const Synth();

  void play(List<SynthPiece> pieces, double volume, {double? lowpass, double? hall}) =>
      synthPlay(pieces: pieces, volume: volume, lowpass: lowpass, hall: hall);

  void fire(double level, double volume) => synthFire(level: level, volume: volume);
}

final synthProvider = Provider<Synth>((_) => const Synth());

/// A note: its number (69 is A of 440 Hz), start and length in seconds, loudness, the note it slides to.
typedef FeelNote = ({double note, double at, double length, double loud, double? to});

/// A tune of an action.
class FeelTune {
  const FeelTune({
    this.wave = SynthWave.square,
    this.notes = const [],
    this.extra = const [],
    this.beats = const [],
    this.every = 2,
  });

  final SynthWave wave;
  final List<FeelNote> notes;

  /// Knocks and noises that go with it.
  final List<SynthPiece> extra;

  /// When a call shakes the window, seconds, and the length of one turn.
  final List<double> beats;
  final double every;
}

/// The blow of one letter.
class FeelHit {
  const FeelHit({
    this.wave = SynthWave.sine,
    this.from = 215,
    this.to = 78,
    this.length = 0.21,
    this.second = 0,
    this.air = 900,
    this.airGain = 0.5,
    this.airLength = 0.09,
  });

  final SynthWave wave;

  /// Hz at the beginning and at the end.
  final double from;
  final double to;
  final double length;

  /// One more tone, so many times higher; 0: none.
  final double second;

  /// Soft noise with it: how high, how loud, how long.
  final double air;
  final double airGain;
  final double airLength;
}

class FeelSound {
  const FeelSound({
    this.volume = 0.45,
    this.bright = 0.65,
    this.hit = const FeelHit(),
    this.tunes = const {},
    this.emoji = const {},
  });

  /// 0…1.
  final double volume;
  final double bright;
  final FeelHit hit;
  final Map<String, FeelTune> tunes;

  /// Emoji → the name of its tune.
  final Map<String, String> emoji;
}

class FeelSounds implements FeelVoice {
  FeelSounds(this._synth, this._sound, this._volume);

  final Synth _synth;
  final FeelSound? Function() _sound;

  /// The volume of all sounds of the app, 1 is the usual one.
  final double Function() _volume;
  final _random = Random();

  double _of(FeelSound s) => (s.volume * 0.8 * _volume()).clamp(0, 1);

  @override
  void knock({double pitch = 1, double gain = 1}) {
    final s = _sound();
    if (s == null) return;
    final h = s.hit;
    final b = s.bright;
    final p = pitch * (0.94 + _random.nextDouble() * 0.12);
    final g = gain * 0.95;
    final sine = h.wave == SynthWave.sine;
    SynthPiece tone(SynthWave wave, double from, double to, double gain, double length) =>
        SynthPiece(kind: SynthKind.knock, wave: wave, from: from * p, to: to * p, gain: gain * g, len: length);
    _synth.play([
      tone(h.wave, h.from, h.to, 0.6, h.length),
      if (h.second > 0) tone(SynthWave.sine, h.from * h.second, h.to * h.second, 0.2, h.length * 0.6),
      // The bright part: overtones of the knock and a short snap of the key itself.
      if (b > 0) ...[
        tone(
          sine ? SynthWave.triangle : SynthWave.square,
          h.from * 2,
          h.to * 2,
          (sine ? 0.34 : 0.12) * b,
          h.length * 0.8,
        ),
        tone(SynthWave.triangle, h.from * 4.02, h.to * 3.4, 0.2 * b, h.length * 0.4),
        _snap(1800 + 6500 * b, 0.3 * b * g, 0.02 + 0.03 * b),
      ],
      if (h.air > 0) _air(h.air * p * (1 + 2.2 * b), h.air * 0.4, h.airGain * g * (1 + 0.5 * b), h.airLength),
    ], _of(s));
  }

  static SynthPiece _air(double from, double to, double gain, double length, {double at = 0}) =>
      SynthPiece(kind: SynthKind.air, wave: SynthWave.sine, from: from, to: to, gain: gain, len: length, at: at);

  static SynthPiece _snap(double hz, double gain, double length) =>
      SynthPiece(kind: SynthKind.snap, wave: SynthWave.sine, from: hz, to: hz, gain: gain, len: length);

  static SynthPiece _tone(SynthWave wave, double from, double to, double gain, double length, {double at = 0}) =>
      SynthPiece(kind: SynthKind.knock, wave: wave, from: from, to: to, gain: gain, len: length, at: at);

  /// The big one: a crack, a body that sinks below hearing, and a roll that dies in a hall.
  @override
  void boom(double power) {
    final s = _sound();
    if (s == null) return;
    final b = s.bright;
    final p = power;
    final volume = _of(s);
    _synth
      ..play(
        [
          _air(1800 + 5200 * b, 300, 0.6 + 0.6 * b, 0.06 + 0.05 * b),
          _air(2400 * b + 300, 160, 0.55 * b, 0.5 + p * 0.4, at: 0.02),
          _tone(SynthWave.sine, 170, 34, 1.25, 0.85 + p * 0.7),
          _tone(SynthWave.triangle, 88, 29, 0.6, 0.6 + p * 0.5, at: 0.012),
          _air(700 + p * 500, 55, 1.1, 0.9 + p * 1.1, at: 0.01),
          for (var i = 0; i < 3 + p * 4; i++)
            _air(240, 60, 0.45 * (1 - i * 0.11), 0.3, at: 0.22 + i * 0.13 + _random.nextDouble() * 0.06),
        ],
        volume,
        hall: p,
      )
      ..play([if (b > 0) _snap(1500 + 6000 * b, 0.7 * b, 0.1 + 0.12 * b)], volume);
  }

  /// `false`: there is no such tune.
  bool tune(String? name) {
    final s = _sound();
    final t = s?.tunes[name];
    if (s == null || t == null) return false;
    double hz(double note) => 440 * pow(2, (note - 69) / 12).toDouble();
    if (t.notes.isNotEmpty) {
      _synth.play(
        [
          for (final n in t.notes)
            SynthPiece(
              kind: SynthKind.note,
              wave: t.wave,
              from: hz(n.note),
              to: hz(n.to ?? n.note),
              gain: 0.2 * n.loud,
              len: n.length,
              at: n.at,
            ),
        ],
        _of(s),
        lowpass: 1100 + 5200 * s.bright,
      );
    }
    if (t.extra.isNotEmpty) _synth.play(t.extra, _of(s));
    return true;
  }

  @override
  void act(String name) => tune(name);

  @override
  void emoji(String emoji) {
    if (!tune(_sound()?.emoji[emoji])) tune('emoji');
  }

  @override
  void ignite() {
    final s = _sound();
    if (s == null) return;
    _synth.play(const [flare], _of(s));
  }

  /// Something catches fire.
  static const flare = SynthPiece(
    kind: SynthKind.air,
    wave: SynthWave.sine,
    from: 120,
    to: 140,
    gain: 0.9,
    len: 1.1,
    attack: 0.25,
    top: 1500,
  );

  @override
  void fire(double level) {
    final s = _sound();
    _synth.fire(s == null ? 0 : level, s == null ? 0 : _of(s));
  }
}
