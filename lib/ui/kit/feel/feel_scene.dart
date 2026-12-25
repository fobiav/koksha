import 'dart:math';

import 'package:flutter/widgets.dart';

import '../app_press_area.dart';
import 'feel_fire.dart';
import 'feel_glyphs.dart';
import 'feel_quads.dart';
import 'feel_spec.dart';

/// A letter in the air.
class FeelLetter {
  FeelLetter(this.char, this.at, this.born, this.strength);

  final String char;
  final Offset at;
  double born;
  final double strength;

  /// It is in the field now.
  bool get done => _done;
  bool _done = false;
  VoidCallback? onLanded;

  void land() {
    if (_done) return;
    _done = true;
    onLanded?.call();
  }
}

class _Bit {
  _Bit(
    this.x,
    this.y,
    this.vx,
    this.vy,
    this.size,
    this.color,
    this.left, {
    this.pull = 0.22,
    this.heart = false,
    this.wait = 0,
  });

  double x;
  double y;
  double vx;
  double vy;
  final double size;
  final Color color;
  int left;
  final double pull;
  final bool heart;

  /// Steps it stays where it is before it moves.
  double wait;
}

typedef _Star = ({Offset at, double born, double strength});
typedef _Wave = ({Offset at, double born, double power});
typedef _Pop = ({String emoji, Offset from, Offset to, double strength, double born});
typedef _Jolt = ({RenderPressArea area, Rect rect, double born});

/// Everything that flies over the window, its shaking and its fire. Time is given from outside, ms.
class FeelScene {
  FeelScene(this.voice);

  final FeelVoice voice;
  final glyphs = FeelGlyphs();
  final _random = Random();
  final _quads = FeelQuads();
  final _fire = FeelFire();
  late FeelStyle _style;

  FeelSpec? _spec;
  FeelSpec? get spec => _spec;
  set spec(FeelSpec? value) {
    _spec = value;
    if (value == null) {
      clear();
      return;
    }
    _style = value.style;
    glyphs.prepare(_usual.characters, value.emoji.keys);
  }

  static const _usual =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!?.,:;-()"\'/*+='
      'абвгдеёжзийклмнопрстуфхцчшщъыьэюяАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ';

  Size size = Size.zero;

  /// Less motion: the window does not shake.
  bool calm = false;

  final _letters = <FeelLetter>[];
  final _bits = <_Bit>[];
  final _stars = <_Star>[];
  final _waves = <_Wave>[];
  final _pops = <_Pop>[];
  final _jolts = <_Jolt>[];
  double _quake = 0;
  double _flash = 0;
  int combo = 0;
  double _struck = double.negativeInfinity;
  bool _lit = false;
  double _now = 0;

  /// How far the window is moved now.
  Offset shift = Offset.zero;

  /// The field where the person writes: the fire does not cover it.
  RRect? clean;

  static const _comboLasts = 1300;

  bool get raging => switch (_spec) {
    final s? => s.rage > 0 && combo >= s.rage,
    null => false,
  };

  bool get idle =>
      _letters.isEmpty &&
      _bits.isEmpty &&
      _stars.isEmpty &&
      _waves.isEmpty &&
      _pops.isEmpty &&
      _jolts.isEmpty &&
      _quake < 0.1 &&
      _flash <= 0 &&
      combo == 0 &&
      _fire.out;

  void clear() {
    for (final l in _letters) {
      l.land();
    }
    for (final j in _jolts) {
      j.area.jolt = null;
    }
    _letters.clear();
    _bits.clear();
    _stars.clear();
    _waves.clear();
    _pops.clear();
    _jolts.clear();
    _quake = 0;
    _flash = 0;
    combo = 0;
    shift = Offset.zero;
    if (_fire.level > 0) voice.fire(0);
    _fire
      ..level = 0
      ..dispose();
    _lit = false;
  }

  void dispose() {
    clear();
    _fire.dispose();
  }

  // --- What happens ---

  double _signed(double by) => (_random.nextDouble() - 0.5) * by;

  T _any<T>(List<T> of) => of[_random.nextInt(of.length)];

  void shake(double by) => _quake = min(_quake + by * (raging ? 1.6 : 1), 30);

  void flash(double by) => _flash = max(_flash, by);

  void burst(Offset at, int count, [double power = 1]) {
    for (var i = 0; i < count * (raging ? 2 : 1); i++) {
      final angle = _random.nextDouble() * 2 * pi;
      final speed = (1 + _random.nextDouble() * 4) * power;
      _bits.add(
        _Bit(
          at.dx,
          at.dy,
          cos(angle) * speed,
          sin(angle) * speed - 2 * power,
          _style.pixel * (1 + _random.nextInt(2)),
          _any(_style.bits),
          30 + _random.nextInt(24),
        ),
      );
    }
    if (_bits.length > 1400) _bits.removeRange(0, _bits.length - 1400);
  }

  /// A key: the letters in a row grow.
  void strike(double now) {
    combo = now - _struck < _comboLasts ? combo + 1 : 1;
    _struck = now;
  }

  /// A letter was typed at [at].
  FeelLetter letter(String char, Offset at, double now) {
    final heavy = isHeavy(char);
    // The one before makes way at once.
    for (final l in _letters) {
      l.born = min(l.born, now - _style.life * 0.62);
    }
    final l = FeelLetter(char, at, now, heavy ? 1.5 : 1);
    _letters.add(l);
    glyphs.letter(char);
    burst(at, heavy ? 14 : 7, heavy ? 1.4 : 1);
    if (_style.star) _stars.add((at: at.translate(0, -24), born: now, strength: l.strength));
    return l;
  }

  bool isHeavy(String char) => _spec!.heavy && (char == '!' || char != char.toLowerCase());

  /// An erased letter falls down.
  void crumbleLetter(String char, Offset at) {
    final g = glyphs.letter(char);
    if (g == null) return;
    for (final c in g.cells) {
      final p = c * g.unit;
      _bits.add(_Bit(at.dx + p.dx * 2, at.dy + p.dy * 2, p.dx * 0.12, _random.nextDouble(), 2, _any(_style.bits), 34));
    }
  }

  /// A message turns into pixels of its own colour, row by row.
  void crumble(Rect rect, Color? color) {
    const ink = [Color(0xFFF1F5F8), Color(0xFFCFE0EF)];
    var q = _style.pixel * 2;
    // A long one crumbles in bigger pieces.
    q = max(q, sqrt(rect.width * rect.height / 1200));
    for (var y = rect.top; y < rect.bottom; y += q) {
      final down = (y - rect.top) / rect.height;
      for (var x = rect.left; x < rect.right; x += q) {
        if (color == null && _random.nextBool()) continue;
        final middle = (down - 0.5).abs() < 0.22 && _random.nextDouble() < 0.3;
        _bits.add(
          _Bit(
            x,
            y,
            _signed(1.6),
            -_random.nextDouble() * 0.6,
            q,
            middle || color == null ? _any(ink) : color,
            70 + _random.nextInt(24),
            pull: 0.2,
            wait: (1 - down) * 10 + _random.nextDouble() * 9,
          ),
        );
      }
    }
  }

  /// Pixels fly from a message to the place where the answer to it is written.
  void stream(Offset from, Offset to) {
    for (var i = 0; i < 16; i++) {
      _bits.add(
        _Bit(
          from.dx + _signed(50),
          from.dy,
          (to.dx - from.dx) / 34,
          (to.dy - from.dy) / 34,
          _style.pixel * 2,
          _style.face[i % _style.face.length],
          34,
          pull: 0,
          wait: i.toDouble(),
        ),
      );
    }
  }

  void wave(Offset at, double power, double now) => _waves.add((at: at, born: now, power: power));

  void jolt(RenderPressArea area, Rect rect, double now) {
    _jolts
      ..removeWhere((j) => j.area == area)
      ..add((area: area, rect: rect, born: now));
  }

  /// An emoji of big pixels jumps out at [from] and flies into its place.
  void pop(String emoji, Offset from, Offset to, double now, [double strength = 1]) =>
      _pops.add((emoji: emoji, from: from, to: to, strength: strength, born: now));

  /// Its pixels fly apart as it means.
  void fly(String emoji, Offset at, [int times = 1]) {
    final how = _spec!.emoji[emoji] ?? FeelFly.up;
    final own = [for (final (_, c) in glyphs.sprite(emoji) ?? const <(Offset, Color)>[]) c];
    final colors = own.isEmpty ? _style.bits : own;
    final q = _style.pixel;
    double r() => _random.nextDouble();
    void add(int count, _Bit Function(int i, double size) make) {
      for (var i = 0; i < count * times; i++) {
        _bits.add(make(i, q * (1 + _random.nextInt(2))));
      }
    }

    (double, double) around(double least, double more) {
      final a = r() * 2 * pi;
      final p = least + r() * more;
      return (cos(a) * p, sin(a) * p);
    }

    int life(int least, int more) => least + _random.nextInt(more);
    switch (how) {
      case FeelFly.hearts:
        const red = [Color(0xFFFF2D55), Color(0xFFFF6B88), Color(0xFFD3123F)];
        add(12, (_, _) {
          final size = q > 3 ? 3.0 : 2.0;
          return _Bit(at.dx, at.dy, _signed(4), -2 - r() * 3, size, _any(red), life(60, 40), pull: -0.02, heart: true);
        });
      case FeelFly.tears:
        const blue = [Color(0xFF5EC4FF), Color(0xFF2F8FE0), Color(0xFFBFE6FF)];
        add(30, (i, size) {
          final side = i.isEven ? -1 : 1;
          final x = at.dx + side * (8 + r() * 14);
          return _Bit(x, at.dy, side * r(), -1 - r() * 2, size, _any(blue), life(60, 50), pull: 0.16);
        });
      case FeelFly.confetti:
        const many = [
          Color(0xFFFF3B5C),
          Color(0xFFFFD23A),
          Color(0xFF38D66B),
          Color(0xFF4AA3FF),
          Color(0xFFC86BFF),
          Color(0xFFFFFFFF),
        ];
        add(60, (_, size) {
          final (x, y) = around(2, 6);
          return _Bit(at.dx, at.dy, x, y - 3, size, _any(many), life(70, 50), pull: 0.12);
        });
      case FeelFly.flame:
        final hot = _style.fire.sublist(2);
        add(70, (_, size) {
          return _Bit(
            at.dx + _signed(46),
            at.dy,
            _signed(1.4),
            -1.5 - r() * 4,
            size,
            _any(hot),
            life(40, 36),
            pull: -0.04,
          );
        });
      case FeelFly.splat:
        add(44, (_, size) => _Bit(at.dx, at.dy, _signed(9), -r() * 4, size, _any(colors), life(46, 30), pull: 0.34));
      case FeelFly.rage:
        const angry = [Color(0xFFFF2A1A), Color(0xFFFF7A1A), Color(0xFF7A0A0A)];
        add(50, (_, size) {
          final (x, y) = around(5, 4);
          return _Bit(at.dx, at.dy, x, y, size, _any(angry), life(24, 14), pull: 0);
        });
        flash(0.2);
      case FeelFly.up || FeelFly.jump:
        add(30, (_, size) {
          final (x, y) = around(1, 4);
          return _Bit(at.dx, at.dy, x, y - 2, size, _any(colors), life(46, 30));
        });
    }
    shake(switch (how) {
      FeelFly.rage => 14,
      FeelFly.splat => 9,
      FeelFly.jump => 8,
      _ => 5,
    });
  }

  // --- Time ---

  /// One step, sixty times a second.
  void step(double now) {
    final spec = _spec;
    if (spec == null) return;
    _now = now;
    if (now - _struck >= _comboLasts) combo = 0;
    _burn(spec, now);
    _bits.removeWhere((b) {
      if (b.wait > 0) {
        b.wait--;
        return false;
      }
      b
        ..x += b.vx
        ..y += b.vy
        ..vy += b.pull;
      return --b.left <= 0;
    });
    _waves.removeWhere((w) => now - w.born >= 520);
    _stars.removeWhere((s) => now - s.born >= 170);
    _pops.removeWhere((p) => now - p.born >= 760);
    _letters.removeWhere((l) {
      if (now - l.born >= _style.life) l.land();
      return l.done;
    });
    _jolts.removeWhere((j) {
      final p = (now - j.born) / _joltLasts;
      j.area.jolt = p >= 1 || calm ? null : _joltAt(p, spec.shake);
      return p >= 1;
    });
    if (_flash > 0) _flash -= 0.12;
    final by = calm ? 0.0 : _quake * spec.shake * 2;
    final q = _style.pixel;
    double move() => (_signed(by) / q * 1.6).roundToDouble() * q;
    shift = by > 0.6 ? Offset(move(), move()) : Offset.zero;
    _quake *= 0.86;
  }

  void _burn(FeelSpec spec, double now) {
    // It smoulders from the half of the way, flares at the end of it and grows on.
    final early = (spec.rage / 2).floor();
    final want = spec.rage <= 0 || combo < early
        ? 0.0
        : !raging
        ? (combo - early + 1) / (spec.rage - early + 1) * 0.3
        : min(1.0, 0.62 + (combo - spec.rage) * 0.012);
    if (raging && !_lit) {
      voice.ignite();
      flash(0.45);
      _quake = 26;
      for (var i = 0; i < 9; i++) {
        burst(Offset(size.width * (i + 0.5) / 9, size.height - 10), 8, 2);
      }
    }
    _lit = raging;
    final before = _fire.level;
    _fire.step(size, _style, want, now);
    if ((_fire.level * 20).round() != (before * 20).round()) voice.fire(_fire.level);
  }

  static const _joltLasts = 340;

  /// A pressed button is thrown about for a third of a second.
  static (Offset, double) _joltAt(double p, double shake) {
    const way = [
      (0.0, 0.0, 1.06),
      (-6.0, 3.0, 1.1),
      (6.0, -3.0, 1.0),
      (-6.0, -3.0, 1.05),
      (3.0, 3.0, 1.0),
      (-3.0, 0.0, 1.0),
    ];
    final (x, y, scale) = way[min(way.length - 1, (p * way.length).floor())];
    final much = min(1.0, shake * 2);
    return (Offset(x, y) * much, 1 + (scale - 1) * much);
  }

  // --- Drawing ---

  void paint(Canvas canvas) {
    final spec = _spec;
    if (spec == null) return;
    _fire.paint(canvas, size, _quads, _now, clean);
    for (final w in _waves) {
      _drawWave(canvas, w);
    }
    for (final j in _jolts) {
      _drawJolt(canvas, j);
    }
    _quads.flush(canvas);
    for (final s in _stars) {
      _drawStar(canvas, s);
    }
    for (final l in _letters) {
      _drawLetter(canvas, l, spec);
    }
    for (final b in _bits) {
      _drawBit(canvas, b);
    }
    for (final p in _pops) {
      _drawPop(canvas, p, spec);
    }
    _quads.flush(canvas);
    if (_flash > 0) {
      canvas.drawRect(Offset.zero & size, Paint()..color = Color.fromRGBO(255, 255, 255, min(1, _flash)));
    }
    if (spec.combo && combo > 4) _drawCombo(canvas, spec);
  }

  void _square(Canvas canvas, double x, double y, double side, Color color) =>
      _quads.rect(canvas, x.roundToDouble(), y.roundToDouble(), side, side, color);

  void _drawWave(Canvas canvas, _Wave w) {
    final p = (_now - w.born) / 520;
    if (p >= 1) return;
    final q = _style.pixel * 2;
    final radius = 30 + p * size.width * (0.45 + w.power * 0.35);
    final color = _style.face[1].withValues(alpha: (1 - p) * 0.8);
    final count = min(150, radius * 2 * pi / q / 1.4).floor();
    for (var i = 0; i < count; i++) {
      final a = i / count * 2 * pi;
      _square(
        canvas,
        ((w.at.dx + cos(a) * radius) / q).roundToDouble() * q,
        ((w.at.dy + sin(a) * radius) / q).roundToDouble() * q,
        q * (2 - p),
        color,
      );
    }
  }

  void _drawJolt(Canvas canvas, _Jolt j) {
    if (_now - j.born >= _joltLasts || !j.area.attached) return;
    const black = Color(0xFF000000);
    final hot = _style.bits.first;
    final r = j.rect;
    void bar(double x, double y, double w, double h, Color c) => _quads.rect(canvas, x, y, w, h, c);
    // An outline of pixels without corners, and a coloured shadow under it.
    bar(r.left + 4, r.bottom + 4, r.width, 4, hot);
    bar(r.right + 4, r.top + 8, 4, r.height - 4, hot);
    bar(r.left, r.top - 4, r.width, 4, black);
    bar(r.left, r.bottom, r.width, 4, black);
    bar(r.left - 4, r.top, 4, r.height, black);
    bar(r.right, r.top, 4, r.height, black);
  }

  void _drawStar(Canvas canvas, _Star s) {
    final p = (_now - s.born) / 170;
    if (p >= 1) return;
    final radius = (26 + p * 44) * s.strength;
    final path = Path();
    for (var i = 0; i < 20; i++) {
      final a = i / 20 * 2 * pi;
      final r = i.isOdd ? radius : radius * 0.5;
      final x = ((s.at.dx + cos(a) * r) / 4).roundToDouble() * 4;
      final y = ((s.at.dy + sin(a) * r) / 4).roundToDouble() * 4;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(path, Paint()..color = p < 0.5 ? const Color(0xFFFFFFFF) : _style.face[1]);
  }

  static const _heart = ['0110110', '1111111', '1111111', '0111110', '0011100', '0001000'];

  void _drawBit(Canvas canvas, _Bit b) {
    if (b.wait > 0) {
      _quads.rect(canvas, b.x, b.y, b.size, b.size, b.color);
    } else if (b.heart) {
      final (x, y) = ((b.x / 2).roundToDouble() * 2, (b.y / 2).roundToDouble() * 2);
      for (final (j, row) in _heart.indexed) {
        for (var i = 0; i < row.length; i++) {
          if (row[i] == '1') _quads.rect(canvas, x + i * b.size, y + j * b.size, b.size, b.size, b.color);
        }
      }
    } else {
      final q = _style.pixel;
      _quads.rect(canvas, (b.x / q).roundToDouble() * q, (b.y / q).roundToDouble() * q, b.size, b.size, b.color);
    }
  }

  static const _hot = [Color(0xFFFFF6C8), Color(0xFFFFD23A), Color(0xFFFF7A1A), Color(0xFFE02A12)];

  void _drawLetter(Canvas canvas, FeelLetter l, FeelSpec spec) {
    final s = _style;
    final p = (_now - l.born) / s.life;
    final glyph = glyphs.letter(l.char);
    if (p >= 1 || glyph == null) return;
    final t = (p * 12).floor() / 12;
    final up = t < 0.16
        ? 0.5 + t * 3
        : t < 0.6
        ? 1.0
        : max(0.0, 1 - (t - 0.6) / 0.4);
    final big = (2 + spec.size * 5) * l.strength * (raging ? 1.25 : 1);
    // One cell of the letter and one square of the glyph in it.
    final cell = max(1.0, (1.7 + big * up * 0.8).roundToDouble());
    final side = max(1.0, cell * glyph.unit);
    final x = l.at.dx.clamp(cell * 5, max(cell * 5, size.width - cell * 5)).toDouble();
    final y = l.at.dy - up * (18 + cell * 4);
    final wobble = up > 0 ? (_random.nextInt(3) - 1) * s.pixel * 0.7 : 0.0;
    final depth = (up * (s.depth.dx != 0 && !s.trail ? 5 : 4)).round();
    final cells = glyph.cells;
    double atX(Offset c, int k) => (x + wobble + c.dx * side + k * s.depth.dx * cell * 0.32).roundToDouble();
    double atY(Offset c, int k) => (y + c.dy * side + k * s.depth.dy * cell * 0.32).roundToDouble();
    void box(double x, double y, Color c, [double more = 0]) =>
        _quads.rect(canvas, x - more, y - more, side + more * 2, side + more * 2, c);
    Color front(Offset c) =>
        (raging && !s.trail ? _hot : s.face)[((c.dy * glyph.unit + 4.5) / 2.4).floor().clamp(0, 3)];
    if (s.trail) {
      for (var i = 3; i > 0; i--) {
        final c = s.side.withValues(alpha: 0.13 * i);
        for (final u in cells) {
          box(atX(u, 0) - i * cell * 0.7, atY(u, 0) + i * cell * 0.9, c);
        }
      }
    }
    if (s.cubes) return _drawCubes(canvas, l, cells, t, x, y, side, front);
    final line = max(2.0, cell * 0.4);
    for (final u in cells) {
      box(atX(u, 0), atY(u, 0), s.line, line);
      box(atX(u, depth), atY(u, depth), s.line, line);
    }
    for (var k = depth; k > 0; k--) {
      for (final u in cells) {
        box(atX(u, k), atY(u, k), s.side);
      }
    }
    for (final u in cells) {
      box(atX(u, 0), atY(u, 0), front(u));
    }
  }

  void _drawCubes(
    Canvas canvas,
    FeelLetter l,
    List<Offset> cells,
    double t,
    double x,
    double y,
    double side,
    Color Function(Offset) front,
  ) {
    final s = _style;
    final out = t < 0.16
        ? 1 - t / 0.16
        : t < 0.55
        ? 0.0
        : t < 0.75
        ? (t - 0.55) * 3
        : max(0.0, (1 - t) * 2.4);
    final e = max(1.0, side * 0.42);
    if (out == 0) {
      final line = max(2.0, side * 0.4);
      for (final c in cells) {
        final (a, b) = ((x + c.dx * side).roundToDouble(), (y + c.dy * side).roundToDouble());
        _quads.rect(canvas, a - line, b - line, side + line * 2, side + line * 2, s.line);
      }
    }
    final far = 1 + out * 0.9;
    for (final c in cells) {
      final a = (x + c.dx * side * far).roundToDouble();
      final b = (y + c.dy * side * far + out * out * c.dx * c.dx * 0.6).roundToDouble();
      _quads
        ..shape(canvas, a + side, b, a + side + e, b - e, a + side + e, b + side - e, a + side, b + side, s.side)
        ..shape(canvas, a, b, a + e, b - e, a + side + e, b - e, a + side, b, const Color(0xFFFFECCC))
        ..rect(canvas, a, b, side, side, front(c));
    }
  }

  void _drawPop(Canvas canvas, _Pop p, FeelSpec spec) {
    final t = ((_now - p.born) / 760 * 16).floor() / 16;
    final sprite = glyphs.sprite(p.emoji);
    if (t >= 1 || sprite == null) return;
    final s = _style;
    final up = t < 0.2
        ? t * 5
        : t < 0.6
        ? 1.0
        : 1 - (t - 0.6) / 0.4;
    final gone = t < 0.6 ? 0.0 : (t - 0.6) / 0.4;
    final cell = max(1.0, ((1 + spec.size * 5) * p.strength * up + 1).roundToDouble());
    double inside(double v, double length) => v.clamp(cell * 8, max(cell * 8, length - cell * 8));
    final x = inside(p.from.dx + (p.to.dx - p.from.dx) * gone, size.width);
    final y = inside(p.from.dy + (p.to.dy - p.from.dy) * gone - up * 20, size.height);
    final depth = (4 * up).round();
    final line = max(2.0, cell * 0.4);
    void box(Offset c, int k, Color color, [double more = 0]) => _quads.rect(
      canvas,
      (x + c.dx * cell + k * s.depth.dx * cell * 0.35).roundToDouble() - more,
      (y + c.dy * cell + k * s.depth.dy * cell * 0.35).roundToDouble() - more,
      cell + more * 2,
      cell + more * 2,
      color,
    );
    for (final (c, _) in sprite) {
      box(c, 0, s.line, line);
      box(c, depth, s.line, line);
    }
    for (var k = depth; k > 0; k--) {
      for (final (c, _) in sprite) {
        box(c, k, s.side);
      }
    }
    for (final (c, color) in sprite) {
      box(c, 0, color);
    }
  }

  void _drawCombo(Canvas canvas, FeelSpec spec) {
    final left = 1 - (_now - _struck) / _comboLasts;
    if (left <= 0) return;
    final text = raging && spec.rageTitle.isNotEmpty ? '${spec.rageTitle} x$combo' : 'x$combo';
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: FeelGlyphs.font,
          fontSize: 16,
          height: 1.4,
          color: Color(0xFFFFFFFF),
          decoration: TextDecoration.none,
          shadows: [Shadow(offset: Offset(3, 3))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final right = size.width - 16;
    const top = 74.0;
    painter.paint(canvas, Offset(right - painter.width, top));
    final y = top + painter.height + 2;
    painter.dispose();
    _quads
      ..rect(canvas, right - 120, y, 120, 8, const Color(0x99000000))
      ..rect(canvas, right - 120, y, 120 * left, 8, _style.bits.first)
      ..flush(canvas);
  }
}
