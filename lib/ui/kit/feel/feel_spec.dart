import 'dart:ui';

/// How pieces of an emoji fly apart.
enum FeelFly { up, hearts, jump, flame, tears, rage, confetti, splat }

/// The look of letters, pixels and fire.
class FeelStyle {
  const FeelStyle({
    required this.face,
    required this.side,
    required this.line,
    required this.bits,
    required this.fire,
    this.depth = const Offset(1, 1),
    this.pixel = 4,
    this.life = 500,
    this.star = false,
    this.trail = false,
    this.cubes = false,
  });

  /// A bright one from an arcade.
  static const arcade = FeelStyle(
    face: [Color(0xFFFFFBD0), Color(0xFFFFE14A), Color(0xFFFFB01A), Color(0xFFFF6A13)],
    side: Color(0xFF8A0F2E),
    line: Color(0xFF1A0008),
    bits: [Color(0xFFFFE14A), Color(0xFFFF6A13), Color(0xFFFFFFFF), Color(0xFFFF2D55)],
    fire: [
      Color(0xFF4A0716),
      Color(0xFF9C1010),
      Color(0xFFE03A08),
      Color(0xFFFF7A10),
      Color(0xFFFFB01A),
      Color(0xFFFFE14A),
      Color(0xFFFFFDE0),
    ],
    star: true,
  );

  /// The front of a letter from top to bottom, its side and its outline.
  final List<Color> face;
  final Color side;
  final Color line;

  /// Pixels that fly from a blow.
  final List<Color> bits;

  /// Fire from the coldest to the hottest.
  final List<Color> fire;

  /// Where the side of a letter goes.
  final Offset depth;

  /// The size of a pixel.
  final double pixel;

  /// How long a letter lives, ms.
  final int life;

  /// A flash in the shape of a star under every letter.
  final bool star;

  /// A letter leaves a trail.
  final bool trail;

  /// A letter comes together from cubes and falls apart.
  final bool cubes;
}

/// The app answers every action: letters fly out, the window shakes, there is a fire. What exactly it
/// does is told here, `AppFeel` draws it and [FeelVoice] sounds it.
class FeelSpec {
  const FeelSpec({
    required this.style,
    this.shake = 0.5,
    this.size = 0.5,
    this.combo = true,
    this.rage = 25,
    this.rageTitle = '',
    this.send = true,
    this.crumble = true,
    this.heavy = true,
    this.acts = true,
    this.calls = true,
    this.lines = false,
    this.emoji = const {},
  });

  final FeelStyle style;

  /// 0…1.
  final double shake;
  final double size;

  /// Quick typing is counted, every letter sounds higher.
  final bool combo;

  /// From which letter in a row the window burns; 0: never.
  final int rage;

  /// The word before the count while it burns.
  final String rageTitle;

  /// A big blow of a sent message.
  final bool send;

  /// What is erased falls down in pixels.
  final bool crumble;

  /// Capital letters and "!" are bigger.
  final bool heavy;

  /// Reactions, stickers, replies and deleting.
  final bool acts;

  /// Calls and new messages.
  final bool calls;

  /// The lines of an old television over the window.
  final bool lines;

  final Map<String, FeelFly> emoji;
}

/// The sounds; every one is asked for when it is seen.
abstract interface class FeelVoice {
  /// A blow: 1 is the usual pitch and strength.
  void knock({double pitch = 1, double gain = 1});

  /// A message of this strength (0…1) is sent.
  void boom(double power);

  /// An action by its name (`reply`, `delete`, `sticker`).
  void act(String name);

  /// What an emoji means.
  void emoji(String emoji);

  /// The window catches fire, and how it burns now, 0…1.
  void ignite();
  void fire(double level);
}
