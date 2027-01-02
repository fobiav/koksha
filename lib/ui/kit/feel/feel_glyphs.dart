import 'dart:typed_data';
import 'dart:ui';

import '../../theme/tokens.dart' show emojiFont;

/// Pixels of a letter: their places from its middle, and the size of one in cells of the letter.
typedef FeelGlyph = ({List<Offset> cells, double unit});

/// An emoji of 16 by 16 pixels of its own colours.
typedef FeelSprite = List<(Offset, Color)>;

/// Letters and emoji taken apart into pixels. A picture is read in the background: until then there
/// is nothing to draw, so the usual letters are prepared ahead.
class FeelGlyphs {
  static const font = 'Press Start 2P';

  final _letters = <String, FeelGlyph?>{};
  final _sprites = <String, FeelSprite?>{};

  FeelGlyph? letter(String c) {
    if (!_letters.containsKey(c)) {
      _letters[c] = null;
      _readLetter(c);
    }
    return _letters[c];
  }

  FeelSprite? sprite(String emoji) {
    if (!_sprites.containsKey(emoji)) {
      _sprites[emoji] = null;
      _readSprite(emoji);
    }
    return _sprites[emoji];
  }

  void prepare(Iterable<String> letters, Iterable<String> emoji) {
    letters.forEach(letter);
    emoji.forEach(sprite);
  }

  /// The letters of the old font are drawn on 8 by 8 cells; the ones it does not have are drawn by
  /// another font and need more.
  static bool _inFont(String c) {
    final code = c.runes.first;
    return c.runes.length == 1 && (code > 0x20 && code < 0x180 || code >= 0x370 && code < 0x530);
  }

  Future<void> _readLetter(String c) async {
    final old = _inFont(c);
    final side = old ? 10 : 20;
    final data = await _draw(c, side, font: old ? font : null, size: old ? 8 : 16);
    if (data == null) return;
    final cells = [
      for (var y = 0; y < side; y++)
        for (var x = 0; x < side; x++)
          if (data.getUint8((y * side + x) * 4 + 3) > 110) Offset(x - side / 2 + 0.5, y - side / 2 + 0.5),
    ];
    _letters[c] = (cells: cells, unit: old ? 1 : 0.5);
  }

  Future<void> _readSprite(String emoji) async {
    const side = 16;
    final data = await _draw(emoji, side, size: 13);
    if (data == null) return;
    int level(int v) => (v / 36).round() * 36 > 255 ? 255 : (v / 36).round() * 36;
    _sprites[emoji] = [
      for (var y = 0; y < side; y++)
        for (var x = 0; x < side; x++)
          if (data.getUint8((y * side + x) * 4 + 3) > 120)
            (
              Offset(x - side / 2 + 0.5, y - side / 2 + 0.5),
              Color.fromARGB(
                255,
                level(data.getUint8((y * side + x) * 4)),
                level(data.getUint8((y * side + x) * 4 + 1)),
                level(data.getUint8((y * side + x) * 4 + 2)),
              ),
            ),
    ];
  }

  static Future<ByteData?> _draw(String text, int side, {String? font, required double size}) async {
    final builder = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, maxLines: 1))
      ..pushStyle(
        TextStyle(
          color: const Color(0xFFFFFFFF),
          fontFamily: font,
          fontFamilyFallback: const [emojiFont],
          fontSize: size,
          height: 1,
        ),
      )
      ..addText(text);
    final p = builder.build()..layout(ParagraphConstraints(width: side * 3));
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()));
    // The letters of the old font lie exactly on its cells.
    canvas.drawParagraph(p, Offset(-side.toDouble(), ((side - p.height) / 2).floorToDouble()));
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(side, side);
      final data = await image.toByteData();
      image.dispose();
      return data;
    } finally {
      picture.dispose();
      p.dispose();
    }
  }
}
