import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'feel_quads.dart';
import 'feel_spec.dart';

/// The fire of old games: heat climbs cell by cell, drifts and cools.
class FeelFire {
  final _random = Random();
  int _w = 0;
  int _h = 0;
  Uint8List _heat = Uint8List(0);

  /// Nothing is hot above this row.
  int _top = 0;
  double _cell = 5;
  FeelStyle? _style;
  final _palette = Uint32List(37);
  Image? _image;
  bool _reading = false;
  final _embers = <_Ember>[];

  /// How strongly it burns now, 0…1.
  double level = 0;
  double _since = 0;

  bool get out => level == 0 && _top >= _h && _embers.isEmpty;

  void dispose() {
    _image?.dispose();
    _image = null;
  }

  /// One step, sixty times a second, towards [want].
  void step(Size size, FeelStyle style, double want, double now) {
    level += (want - level) * (want > level ? 0.09 : 0.045);
    if (level < 0.01) level = 0;
    if (out) {
      dispose();
      return;
    }
    _fit(size, style);
    if (now - _since > 32) {
      _since = now;
      _climb(now);
      _read();
      if (level > 0.4) {
        for (var i = 0; i < level * 3; i++) {
          if (_random.nextBool()) continue;
          _embers.add(
            _Ember(
              _random.nextDouble() * size.width,
              size.height - size.height * level * 0.3 * _random.nextDouble(),
              style.pixel * (_random.nextInt(4) == 0 ? 2 : 1),
              50 + _random.nextInt(60),
              _random.nextDouble() * 6,
            ),
          );
        }
        if (_embers.length > 160) _embers.removeRange(0, _embers.length - 160);
      }
    }
    _embers.removeWhere((e) {
      e
        ..y -= 1.6 + e.phase * 0.25
        ..x += sin(now / 260 + e.phase) * 1.1;
      return --e.left <= 0 || e.y <= 0;
    });
  }

  void _fit(Size size, FeelStyle style) {
    if (_style != style) {
      _style = style;
      final hot = style.fire;
      for (var i = 3; i < 37; i++) {
        final c = hot[((i - 3) / 33 * (hot.length - 1)).round()];
        final a = min(255, 40 + i * 11);
        int part(double v) => (v * a).round();
        // Colours of a picture are already multiplied by how solid they are.
        _palette[i] = a << 24 | part(c.b) << 16 | part(c.g) << 8 | part(c.r);
      }
    }
    // A big window burns with bigger cells and not longer.
    _cell = max(style.pixel + 1, size.height / 180);
    final w = (size.width / _cell).ceil();
    final h = (size.height / _cell).ceil();
    if (w == _w && h == _h) return;
    _w = w;
    _h = h;
    _heat = Uint8List(w * h);
    _top = h;
  }

  void _climb(double now) {
    final base = (_h - 1) * _w;
    final cool = max(1.02, 46 / (_h * (0.12 + level * 0.62)) + 0.35);
    for (var x = 0; x < _w; x++) {
      if (level == 0) {
        _heat[base + x] = 0;
        continue;
      }
      final edge = min(x, _w - 1 - x) / _w;
      final side = 1 + max(0, 0.16 - edge) * 1.6;
      final lick = 0.62 + 0.38 * sin(x * 0.13 + now / 310) * sin(x * 0.047 - now / 530);
      final heat = 36 * min(1, level * 2.4) * (0.72 + 0.28 * _random.nextDouble()) * lick * side + 4 * level;
      _heat[base + x] = min(36, heat.toInt());
    }
    var top = level > 0 ? _h - 1 : _h;
    for (var y = max(1, _top - 1); y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        final i = y * _w + x;
        final heat = _heat[i];
        if (heat == 0) {
          _heat[i - _w] = 0;
          continue;
        }
        final r = _random.nextInt(1 << 20);
        final to = (x + 1 - r % 3).clamp(0, _w - 1);
        final next = heat - ((r >> 4) / 65536 * cool * 2 + 0.25).toInt();
        _heat[i - _w - x + to] = max(0, next);
        if (next > 0 && y - 1 < top) top = y - 1;
        if (y < top) top = y;
      }
    }
    _top = top;
  }

  /// The heat as a picture; ready a moment later.
  Future<void> _read() async {
    if (_reading) return;
    _reading = true;
    final pixels = Uint32List(_heat.length);
    for (var i = _top * _w; i < pixels.length; i++) {
      pixels[i] = _palette[_heat[i]];
    }
    try {
      final buffer = await ImmutableBuffer.fromUint8List(pixels.buffer.asUint8List());
      final data = ImageDescriptor.raw(buffer, width: _w, height: _h, pixelFormat: PixelFormat.rgba8888);
      final codec = await data.instantiateCodec();
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      data.dispose();
      buffer.dispose();
      _image?.dispose();
      _image = image;
    } finally {
      _reading = false;
    }
  }

  void paint(Canvas canvas, Size size, FeelQuads quads, double now, RRect? clean) {
    final style = _style;
    if (style == null || out) return;
    if (level > 0) {
      final c = style.fire[3];
      final glow = Gradient.radial(Offset(size.width / 2, size.height), max(size.width, size.height) * 0.8, [
        c.withValues(alpha: 0.4 * (level * (0.75 + sin(now / 70) * 0.12)).clamp(0.0, 1.0)),
        c.withValues(alpha: 0),
      ]);
      canvas.drawRect(Offset.zero & size, Paint()..shader = glow);
    }
    if (_image case final image?) {
      canvas.save();
      // The field where the person writes stays clean: the flames rise from behind it.
      if (clean != null) {
        canvas.clipPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(Offset.zero & size)
            ..addRRect(clean),
        );
      }
      canvas
        ..drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          Rect.fromLTWH(0, size.height - image.height * _cell, image.width * _cell, image.height * _cell),
          Paint()
            ..filterQuality = FilterQuality.none
            ..color = const Color(0xE6FFFFFF),
        )
        ..restore();
    }
    final q = style.pixel;
    for (final e in _embers) {
      final color =
          style.fire[e.left > 60 ? style.fire.length - 1 : (e.left > 30 ? 4 : 2).clamp(0, style.fire.length - 1)];
      quads.rect(canvas, (e.x / q).roundToDouble() * q, (e.y / q).roundToDouble() * q, e.size, e.size, color);
    }
    quads.flush(canvas);
  }
}

class _Ember {
  _Ember(this.x, this.y, this.size, this.left, this.phase);

  double x;
  double y;
  final double size;
  int left;
  final double phase;
}
