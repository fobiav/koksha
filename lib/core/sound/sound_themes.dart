// What the app sounds like: every sound in every theme. A new theme is one more
// value of [SoundTheme] with a melody for each [AppSound].

import 'tones.dart';

/// Sounds of the app. The callers decide what sounds and when.
enum AppSound {
  message,

  /// Someone is calling me (in a loop).
  ring,

  /// While waiting for an answer (in a loop).
  ringback,

  /// Joined and left a call.
  join,
  leave,

  /// Someone in the call started and stopped sharing the screen.
  streamStart,
  streamStop,

  /// Someone came to watch a stream and left it.
  viewerJoin,
  viewerLeave,

  /// Microphone and headphones on and off.
  switchOn,
  switchOff,

  /// A new version is ready.
  update,
}

/// Notes of one sound; [period] is the length of one turn of a loop, s.
class Melody {
  const Melody(this.tones, {this.period});

  final List<Tone> tones;
  final double? period;
}

enum SoundTheme { koksha, calm, newYear, alien, retro, drops, piano }

Melody melodyOf(SoundTheme theme, AppSound sound) => switch (theme) {
  SoundTheme.koksha => _koksha(sound),
  SoundTheme.calm => _calm(sound),
  SoundTheme.newYear => _newYear(sound),
  SoundTheme.alien => _alien(sound),
  SoundTheme.retro => _retro(sound),
  SoundTheme.drops => _drops(sound),
  SoundTheme.piano => _piano(sound),
};

// Notes by their names.
const _c4 = 261.6, _e4 = 329.6, _g4 = 392.0, _a4 = 440.0, _b4 = 493.9;
const _c5 = 523.3, _d5 = 587.3, _e5 = 659.3, _g5 = 784.0, _a5 = 880.0, _b5 = 987.8;
const _c6 = 1046.5, _d6 = 1174.7, _e6 = 1318.5, _f6 = 1396.9, _g6 = 1568.0, _a6 = 1760.0, _c7 = 2093.0;

Melody _koksha(AppSound s) => switch (s) {
  AppSound.message => const Melody([Tone(880, sec: 0.09, volume: 0.08), Tone(1175, sec: 0.09, volume: 0.08)]),
  AppSound.ring => const Melody([
    Tone(660, sec: 0.18, volume: 0.1),
    Tone(880, sec: 0.18, volume: 0.1),
    Tone(660, sec: 0.18, volume: 0.1),
    Tone(880, sec: 0.18, volume: 0.1),
  ], period: 2.2),
  // Three quiet rising notes and a pause.
  AppSound.ringback => const Melody([
    Tone(392, sec: 0.5, volume: 0.05, attack: 0.05),
    Tone(494, sec: 0.5, volume: 0.05, attack: 0.05),
    Tone(587, sec: 1.4, volume: 0.05, attack: 0.05),
  ], period: 5),
  AppSound.join => const Melody([Tone(523), Tone(784)]),
  AppSound.leave => const Melody([Tone(784), Tone(523)]),
  AppSound.streamStart => const Melody([Tone(392, sec: 0.1), Tone(523, sec: 0.1), Tone(784, sec: 0.26)]),
  AppSound.streamStop => const Melody([Tone(784, sec: 0.1), Tone(523, sec: 0.1), Tone(392, sec: 0.26)]),
  AppSound.viewerJoin => const Melody([Tone(988, sec: 0.07, volume: 0.06), Tone(1319, sec: 0.12, volume: 0.06)]),
  AppSound.viewerLeave => const Melody([Tone(1319, sec: 0.07, volume: 0.06), Tone(988, sec: 0.12, volume: 0.06)]),
  AppSound.switchOn => const Melody([Tone(600, sec: 0.06, volume: 0.08, voice: Voice.triangle)]),
  AppSound.switchOff => const Melody([Tone(400, sec: 0.06, volume: 0.08, voice: Voice.triangle)]),
  AppSound.update => const Melody([
    Tone(523, sec: 0.35, volume: 0.06, attack: 0.03),
    Tone(784, sec: 0.5, volume: 0.06, attack: 0.03),
  ]),
};

/// Low, slow and soft.
Melody _calm(AppSound s) => switch (s) {
  AppSound.message => const Melody([
    Tone(_g4, sec: 0.45, volume: 0.09, attack: 0.03),
    Tone(_c5, at: 0.1, sec: 0.6, volume: 0.08, attack: 0.04),
  ]),
  AppSound.ring => const Melody([
    Tone(_c4, sec: 1.8, volume: 0.08, attack: 0.12),
    Tone(_g4, at: 0.3, sec: 1.6, volume: 0.08, attack: 0.08),
    Tone(_c5, at: 0.6, sec: 1.5, volume: 0.08, attack: 0.08),
    Tone(_e5, at: 0.9, sec: 1.6, volume: 0.07, attack: 0.08),
    Tone(_d5, at: 1.6, sec: 1.8, volume: 0.07, attack: 0.08),
  ], period: 4.4),
  AppSound.ringback => const Melody([
    Tone(_c4, sec: 2.2, volume: 0.05, attack: 0.3),
    Tone(_g4, at: 0.4, sec: 2.2, volume: 0.04, attack: 0.3),
  ], period: 5),
  AppSound.join => const Melody([
    Tone(_c4, sec: 0.5, volume: 0.09, attack: 0.03),
    Tone(_g4, at: 0.12, sec: 0.7, volume: 0.08, attack: 0.03),
  ]),
  AppSound.leave => const Melody([
    Tone(_g4, sec: 0.5, volume: 0.08, attack: 0.03),
    Tone(_c4, at: 0.12, sec: 0.7, volume: 0.09, attack: 0.03),
  ]),
  AppSound.streamStart => const Melody([
    Tone(_c4, sec: 0.6, volume: 0.08, attack: 0.04),
    Tone(_e4, at: 0.14, sec: 0.6, volume: 0.07, attack: 0.04),
    Tone(_c5, at: 0.28, sec: 0.9, volume: 0.07, attack: 0.04),
  ]),
  AppSound.streamStop => const Melody([
    Tone(_c5, sec: 0.6, volume: 0.07, attack: 0.04),
    Tone(_e4, at: 0.14, sec: 0.6, volume: 0.07, attack: 0.04),
    Tone(_c4, at: 0.28, sec: 0.9, volume: 0.08, attack: 0.04),
  ]),
  AppSound.viewerJoin => const Melody([Tone(_e5, sec: 0.4, volume: 0.05, attack: 0.03)]),
  AppSound.viewerLeave => const Melody([Tone(_a4, sec: 0.4, volume: 0.06, attack: 0.03)]),
  AppSound.switchOn => const Melody([Tone(_e4, sec: 0.16, volume: 0.1, attack: 0.012)]),
  AppSound.switchOff => const Melody([Tone(_c4, sec: 0.18, volume: 0.1, attack: 0.012)]),
  AppSound.update => const Melody([
    Tone(_c4, sec: 1.2, volume: 0.07, attack: 0.1),
    Tone(_e4, at: 0.2, sec: 1.2, volume: 0.06, attack: 0.1),
    Tone(_g4, at: 0.4, sec: 1.4, volume: 0.06, attack: 0.1),
  ]),
};

/// Bells; the ring is "Jingle Bells" (1857).
Melody _newYear(AppSound s) => switch (s) {
  AppSound.message => const Melody([
    Tone(_e6, sec: 0.35, volume: 0.1, voice: Voice.bell),
    Tone(_g6, at: 0.09, sec: 0.35, volume: 0.09, voice: Voice.bell),
    Tone(_c7, at: 0.18, sec: 0.6, volume: 0.07, voice: Voice.bell),
  ]),
  AppSound.ring => const Melody([
    Tone(_e6, at: 0, sec: 0.35, volume: 0.13, voice: Voice.bell),
    Tone(_e6, at: 0.24, sec: 0.35, volume: 0.13, voice: Voice.bell),
    Tone(_e6, at: 0.48, sec: 0.6, volume: 0.13, voice: Voice.bell),
    Tone(_e6, at: 0.96, sec: 0.35, volume: 0.13, voice: Voice.bell),
    Tone(_e6, at: 1.2, sec: 0.35, volume: 0.13, voice: Voice.bell),
    Tone(_e6, at: 1.44, sec: 0.6, volume: 0.13, voice: Voice.bell),
    Tone(_e6, at: 1.92, sec: 0.35, volume: 0.13, voice: Voice.bell),
    Tone(_g6, at: 2.16, sec: 0.35, volume: 0.12, voice: Voice.bell),
    Tone(_c6, at: 2.4, sec: 0.5, volume: 0.13, voice: Voice.bell),
    Tone(_d6, at: 2.76, sec: 0.25, volume: 0.13, voice: Voice.bell),
    Tone(_e6, at: 2.88, sec: 1.2, volume: 0.13, voice: Voice.bell),
  ], period: 4.8),
  AppSound.ringback => const Melody([
    Tone(_g5, sec: 1.2, volume: 0.06, voice: Voice.bell),
    Tone(_a5, at: 0.45, sec: 1, volume: 0.05, voice: Voice.bell),
    Tone(_g5, at: 0.75, sec: 1, volume: 0.06, voice: Voice.bell),
    Tone(_e5, at: 1.2, sec: 1.8, volume: 0.06, voice: Voice.bell),
  ], period: 5),
  AppSound.join => const Melody([
    Tone(_c6, sec: 0.4, volume: 0.11, voice: Voice.bell),
    Tone(_e6, at: 0.09, sec: 0.4, volume: 0.1, voice: Voice.bell),
    Tone(_g6, at: 0.18, sec: 0.7, volume: 0.09, voice: Voice.bell),
  ]),
  AppSound.leave => const Melody([
    Tone(_g6, sec: 0.4, volume: 0.09, voice: Voice.bell),
    Tone(_e6, at: 0.09, sec: 0.4, volume: 0.1, voice: Voice.bell),
    Tone(_c6, at: 0.18, sec: 0.7, volume: 0.11, voice: Voice.bell),
  ]),
  AppSound.streamStart => const Melody([
    Tone(_g5, sec: 0.35, volume: 0.1, voice: Voice.bell),
    Tone(_c6, at: 0.1, sec: 0.35, volume: 0.1, voice: Voice.bell),
    Tone(_g6, at: 0.2, sec: 0.35, volume: 0.09, voice: Voice.bell),
    Tone(_c7, at: 0.3, sec: 0.8, volume: 0.07, voice: Voice.bell),
  ]),
  AppSound.streamStop => const Melody([
    Tone(_c7, sec: 0.35, volume: 0.07, voice: Voice.bell),
    Tone(_g6, at: 0.1, sec: 0.35, volume: 0.09, voice: Voice.bell),
    Tone(_c6, at: 0.2, sec: 0.35, volume: 0.1, voice: Voice.bell),
    Tone(_g5, at: 0.3, sec: 0.8, volume: 0.1, voice: Voice.bell),
  ]),
  AppSound.viewerJoin => const Melody([
    Tone(_g6, sec: 0.2, volume: 0.07, voice: Voice.bell),
    Tone(_a6, at: 0.08, sec: 0.4, volume: 0.07, voice: Voice.bell),
  ]),
  AppSound.viewerLeave => const Melody([
    Tone(_a6, sec: 0.2, volume: 0.07, voice: Voice.bell),
    Tone(_e6, at: 0.08, sec: 0.4, volume: 0.07, voice: Voice.bell),
  ]),
  AppSound.switchOn => const Melody([Tone(_a6, sec: 0.2, volume: 0.1, voice: Voice.bell)]),
  AppSound.switchOff => const Melody([Tone(_d6, sec: 0.2, volume: 0.11, voice: Voice.bell)]),
  AppSound.update => const Melody([
    Tone(_g5, sec: 0.6, volume: 0.09, voice: Voice.bell),
    Tone(_c6, at: 0.15, sec: 0.6, volume: 0.09, voice: Voice.bell),
    Tone(_e6, at: 0.3, sec: 0.6, volume: 0.08, voice: Voice.bell),
    Tone(_g6, at: 0.45, sec: 1.2, volume: 0.08, voice: Voice.bell),
  ]),
};

/// Sliding and trembling, as from a flying saucer.
Melody _alien(AppSound s) => switch (s) {
  AppSound.message => const Melody([
    Tone(700, to: 1900, sec: 0.14, volume: 0.09),
    Tone(1900, to: 1100, at: 0.12, sec: 0.22, volume: 0.09, vibrato: 0.06),
  ]),
  AppSound.ring => const Melody([
    Tone(320, to: 1250, sec: 0.55, volume: 0.1, vibrato: 0.05, fadeOut: false, attack: 0.05),
    Tone(1250, to: 420, at: 0.55, sec: 0.5, volume: 0.1, vibrato: 0.05, fadeOut: false, attack: 0.02),
    Tone(320, to: 1500, at: 1.1, sec: 0.55, volume: 0.1, vibrato: 0.05, fadeOut: false, attack: 0.05),
    Tone(1500, to: 700, at: 1.65, sec: 0.7, volume: 0.1, vibrato: 0.08),
  ], period: 3.2),
  AppSound.ringback => const Melody([
    Tone(210, to: 260, sec: 1.6, volume: 0.06, vibrato: 0.03, attack: 0.3),
    Tone(640, to: 520, at: 0.5, sec: 1.4, volume: 0.03, vibrato: 0.05, attack: 0.3),
  ], period: 4),
  AppSound.join => const Melody([Tone(260, to: 1400, sec: 0.42, volume: 0.11, vibrato: 0.04)]),
  AppSound.leave => const Melody([Tone(1400, to: 220, sec: 0.5, volume: 0.11, vibrato: 0.04)]),
  AppSound.streamStart => const Melody([
    Tone(200, to: 900, sec: 0.35, volume: 0.1, vibrato: 0.06),
    Tone(900, to: 1700, at: 0.3, sec: 0.35, volume: 0.09, vibrato: 0.08),
  ]),
  AppSound.streamStop => const Melody([
    Tone(1700, to: 900, sec: 0.35, volume: 0.09, vibrato: 0.08),
    Tone(900, to: 180, at: 0.3, sec: 0.4, volume: 0.1, vibrato: 0.06),
  ]),
  AppSound.viewerJoin => const Melody([Tone(900, to: 1500, sec: 0.16, volume: 0.06, vibrato: 0.05)]),
  AppSound.viewerLeave => const Melody([Tone(1500, to: 800, sec: 0.18, volume: 0.06, vibrato: 0.05)]),
  AppSound.switchOn => const Melody([Tone(500, to: 1100, sec: 0.09, volume: 0.1)]),
  AppSound.switchOff => const Melody([Tone(900, to: 350, sec: 0.1, volume: 0.1)]),
  AppSound.update => const Melody([
    Tone(300, to: 900, sec: 0.6, volume: 0.07, vibrato: 0.04, attack: 0.05),
    Tone(900, to: 1350, at: 0.45, sec: 0.8, volume: 0.07, vibrato: 0.07, attack: 0.05),
  ]),
};

/// Eight bits.
Melody _retro(AppSound s) => switch (s) {
  AppSound.message => const Melody([
    Tone(_b5, sec: 0.08, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_e6, at: 0.08, sec: 0.32, volume: 0.07, voice: Voice.square),
  ]),
  AppSound.ring => const Melody([
    Tone(_c5, at: 0, sec: 0.1, volume: 0.08, voice: Voice.square, fadeOut: false),
    Tone(_e5, at: 0.11, sec: 0.1, volume: 0.08, voice: Voice.square, fadeOut: false),
    Tone(_g5, at: 0.22, sec: 0.1, volume: 0.08, voice: Voice.square, fadeOut: false),
    Tone(_c6, at: 0.33, sec: 0.2, volume: 0.08, voice: Voice.square),
    Tone(_g5, at: 0.55, sec: 0.1, volume: 0.08, voice: Voice.square, fadeOut: false),
    Tone(_c6, at: 0.66, sec: 0.35, volume: 0.08, voice: Voice.square),
    Tone(_d5, at: 1.1, sec: 0.1, volume: 0.08, voice: Voice.square, fadeOut: false),
    Tone(_g5, at: 1.21, sec: 0.1, volume: 0.08, voice: Voice.square, fadeOut: false),
    Tone(_b5, at: 1.32, sec: 0.1, volume: 0.08, voice: Voice.square, fadeOut: false),
    Tone(_d6, at: 1.43, sec: 0.45, volume: 0.08, voice: Voice.square),
  ], period: 2.8),
  AppSound.ringback => const Melody([
    Tone(_e5, sec: 0.12, volume: 0.04, voice: Voice.square, fadeOut: false),
    Tone(_g5, at: 0.16, sec: 0.12, volume: 0.04, voice: Voice.square, fadeOut: false),
    Tone(_e5, at: 0.32, sec: 0.3, volume: 0.04, voice: Voice.square),
  ], period: 3.5),
  AppSound.join => const Melody([
    Tone(_c5, at: 0, sec: 0.06, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_e5, at: 0.06, sec: 0.06, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_g5, at: 0.12, sec: 0.06, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_c6, at: 0.18, sec: 0.2, volume: 0.07, voice: Voice.square),
  ]),
  AppSound.leave => const Melody([
    Tone(_c6, at: 0, sec: 0.06, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_g5, at: 0.06, sec: 0.06, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_e5, at: 0.12, sec: 0.06, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_c5, at: 0.18, sec: 0.2, volume: 0.07, voice: Voice.square),
  ]),
  AppSound.streamStart => const Melody([
    Tone(_c5, sec: 0.08, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_c6, at: 0.09, sec: 0.08, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_g5, at: 0.18, sec: 0.08, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_e6, at: 0.27, sec: 0.25, volume: 0.07, voice: Voice.square),
  ]),
  AppSound.streamStop => const Melody([
    Tone(_e6, sec: 0.08, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_g5, at: 0.09, sec: 0.08, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_c6, at: 0.18, sec: 0.08, volume: 0.07, voice: Voice.square, fadeOut: false),
    Tone(_c5, at: 0.27, sec: 0.25, volume: 0.07, voice: Voice.square),
  ]),
  AppSound.viewerJoin => const Melody([
    Tone(_a5, sec: 0.05, volume: 0.05, voice: Voice.square, fadeOut: false),
    Tone(_d6, at: 0.05, sec: 0.12, volume: 0.05, voice: Voice.square),
  ]),
  AppSound.viewerLeave => const Melody([
    Tone(_d6, sec: 0.05, volume: 0.05, voice: Voice.square, fadeOut: false),
    Tone(_a5, at: 0.05, sec: 0.12, volume: 0.05, voice: Voice.square),
  ]),
  AppSound.switchOn => const Melody([Tone(_g5, to: _c6, sec: 0.07, volume: 0.07, voice: Voice.square)]),
  AppSound.switchOff => const Melody([Tone(_g5, to: _c5, sec: 0.07, volume: 0.07, voice: Voice.square)]),
  AppSound.update => const Melody([
    Tone(_g5, at: 0, sec: 0.1, volume: 0.06, voice: Voice.square, fadeOut: false),
    Tone(_g5, at: 0.12, sec: 0.1, volume: 0.06, voice: Voice.square, fadeOut: false),
    Tone(_g5, at: 0.24, sec: 0.1, volume: 0.06, voice: Voice.square, fadeOut: false),
    Tone(_c6, at: 0.36, sec: 0.5, volume: 0.06, voice: Voice.square),
  ]),
};

/// Drops of water; for calls also a bird.
Melody _drops(AppSound s) => switch (s) {
  AppSound.message => const Melody([
    Tone(420, to: 1150, sec: 0.09, volume: 0.13),
    Tone(560, to: 1500, at: 0.13, sec: 0.1, volume: 0.1),
  ]),
  AppSound.ring => const Melody([
    Tone(420, to: 1050, at: 0, sec: 0.1, volume: 0.13),
    Tone(560, to: 1400, at: 0.18, sec: 0.1, volume: 0.13),
    Tone(480, to: 1200, at: 0.36, sec: 0.1, volume: 0.13),
    Tone(2300, to: 3100, at: 0.7, sec: 0.12, volume: 0.06),
    Tone(3100, to: 2500, at: 0.84, sec: 0.12, volume: 0.06),
    Tone(2300, to: 3300, at: 1, sec: 0.2, volume: 0.06, vibrato: 0.04),
    Tone(420, to: 1050, at: 1.4, sec: 0.1, volume: 0.13),
    Tone(640, to: 1600, at: 1.58, sec: 0.12, volume: 0.12),
  ], period: 2.8),
  AppSound.ringback => const Melody([
    Tone(380, to: 900, sec: 0.1, volume: 0.07),
    Tone(520, to: 1250, at: 0.5, sec: 0.1, volume: 0.05),
    Tone(440, to: 1050, at: 0.8, sec: 0.1, volume: 0.04),
  ], period: 3.2),
  AppSound.join => const Melody([
    Tone(330, to: 800, sec: 0.1, volume: 0.14),
    Tone(500, to: 1300, at: 0.1, sec: 0.12, volume: 0.12),
  ]),
  AppSound.leave => const Melody([
    Tone(500, to: 1300, sec: 0.1, volume: 0.12),
    Tone(300, to: 700, at: 0.11, sec: 0.14, volume: 0.14),
  ]),
  AppSound.streamStart => const Melody([
    Tone(330, to: 800, sec: 0.1, volume: 0.13),
    Tone(440, to: 1100, at: 0.12, sec: 0.1, volume: 0.12),
    Tone(2300, to: 3200, at: 0.28, sec: 0.18, volume: 0.05, vibrato: 0.04),
  ]),
  AppSound.streamStop => const Melody([
    Tone(3200, to: 2300, sec: 0.18, volume: 0.05, vibrato: 0.04),
    Tone(440, to: 1100, at: 0.2, sec: 0.1, volume: 0.12),
    Tone(300, to: 700, at: 0.32, sec: 0.14, volume: 0.13),
  ]),
  AppSound.viewerJoin => const Melody([Tone(700, to: 1700, sec: 0.08, volume: 0.08)]),
  AppSound.viewerLeave => const Melody([Tone(600, to: 260, sec: 0.12, volume: 0.09)]),
  AppSound.switchOn => const Melody([Tone(500, to: 1200, sec: 0.06, volume: 0.13)]),
  AppSound.switchOff => const Melody([Tone(300, to: 620, sec: 0.07, volume: 0.14)]),
  AppSound.update => const Melody([
    Tone(330, to: 800, sec: 0.12, volume: 0.1),
    Tone(420, to: 1000, at: 0.2, sec: 0.12, volume: 0.1),
    Tone(560, to: 1400, at: 0.4, sec: 0.14, volume: 0.09),
    Tone(2400, to: 3200, at: 0.65, sec: 0.25, volume: 0.05, vibrato: 0.04),
  ]),
};

/// Piano, with a wooden knock on the buttons.
Melody _piano(AppSound s) => switch (s) {
  AppSound.message => const Melody([
    Tone(_e5, sec: 0.5, volume: 0.13, voice: Voice.piano),
    Tone(_a5, at: 0.1, sec: 0.8, volume: 0.12, voice: Voice.piano),
  ]),
  AppSound.ring => const Melody([
    Tone(_a4, at: 0, sec: 1.4, volume: 0.13, voice: Voice.piano),
    Tone(_c5, at: 0.2, sec: 1.2, volume: 0.12, voice: Voice.piano),
    Tone(_e5, at: 0.4, sec: 1.1, volume: 0.12, voice: Voice.piano),
    Tone(_a5, at: 0.6, sec: 1.2, volume: 0.12, voice: Voice.piano),
    Tone(_g5, at: 1, sec: 0.9, volume: 0.12, voice: Voice.piano),
    Tone(_e5, at: 1.2, sec: 1.2, volume: 0.12, voice: Voice.piano),
    Tone(_g4, at: 1.6, sec: 1.4, volume: 0.13, voice: Voice.piano),
    Tone(_b4, at: 1.8, sec: 1.2, volume: 0.12, voice: Voice.piano),
    Tone(_d5, at: 2, sec: 1.4, volume: 0.12, voice: Voice.piano),
  ], period: 4),
  AppSound.ringback => const Melody([
    Tone(_c4, sec: 1.6, volume: 0.06, voice: Voice.piano),
    Tone(_e4, at: 0.35, sec: 1.5, volume: 0.06, voice: Voice.piano),
    Tone(_g4, at: 0.7, sec: 1.8, volume: 0.06, voice: Voice.piano),
  ], period: 5),
  AppSound.join => const Melody([
    Tone(_c5, sec: 0.5, volume: 0.13, voice: Voice.piano),
    Tone(_g5, at: 0.1, sec: 0.8, volume: 0.12, voice: Voice.piano),
  ]),
  AppSound.leave => const Melody([
    Tone(_g5, sec: 0.5, volume: 0.12, voice: Voice.piano),
    Tone(_c5, at: 0.1, sec: 0.8, volume: 0.13, voice: Voice.piano),
  ]),
  AppSound.streamStart => const Melody([
    Tone(_c5, sec: 0.5, volume: 0.12, voice: Voice.piano),
    Tone(_e5, at: 0.1, sec: 0.5, volume: 0.11, voice: Voice.piano),
    Tone(_c6, at: 0.2, sec: 0.9, volume: 0.11, voice: Voice.piano),
  ]),
  AppSound.streamStop => const Melody([
    Tone(_c6, sec: 0.5, volume: 0.11, voice: Voice.piano),
    Tone(_e5, at: 0.1, sec: 0.5, volume: 0.11, voice: Voice.piano),
    Tone(_c5, at: 0.2, sec: 0.9, volume: 0.12, voice: Voice.piano),
  ]),
  AppSound.viewerJoin => const Melody([
    Tone(_e5, sec: 0.4, volume: 0.07, voice: Voice.piano),
    Tone(_b5, at: 0.08, sec: 0.5, volume: 0.06, voice: Voice.piano),
  ]),
  AppSound.viewerLeave => const Melody([
    Tone(_b5, sec: 0.4, volume: 0.06, voice: Voice.piano),
    Tone(_e5, at: 0.08, sec: 0.5, volume: 0.07, voice: Voice.piano),
  ]),
  AppSound.switchOn => const Melody([Tone(_c6, sec: 0.12, volume: 0.12, voice: Voice.wood)]),
  AppSound.switchOff => const Melody([Tone(_f6 / 2, sec: 0.14, volume: 0.13, voice: Voice.wood)]),
  AppSound.update => const Melody([
    Tone(_c5, sec: 1.2, volume: 0.09, voice: Voice.piano),
    Tone(_e5, at: 0.12, sec: 1.2, volume: 0.08, voice: Voice.piano),
    Tone(_g5, at: 0.24, sec: 1.2, volume: 0.08, voice: Voice.piano),
    Tone(_c6, at: 0.36, sec: 1.4, volume: 0.08, voice: Voice.piano),
  ]),
};
