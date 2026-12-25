import 'dart:typed_data';
import 'dart:ui';

/// Squares of one colour each, drawn by one order: there are thousands of them in a frame.
class FeelQuads {
  /// Corners are counted with 16 bits.
  static const _most = 16000;

  final _at = Float32List(_most * 8);
  final _colors = Int32List(_most * 4);
  int _count = 0;
  static final _indices = () {
    final i = Uint16List(_most * 6);
    for (var q = 0; q < _most; q++) {
      final (a, b) = (q * 6, q * 4);
      i
        ..[a] = b
        ..[a + 1] = b + 1
        ..[a + 2] = b + 2
        ..[a + 3] = b
        ..[a + 4] = b + 2
        ..[a + 5] = b + 3;
    }
    return i;
  }();

  final _paint = Paint()..isAntiAlias = false;

  void rect(Canvas canvas, double x, double y, double w, double h, Color color) =>
      shape(canvas, x, y, x + w, y, x + w, y + h, x, y + h, color);

  void shape(
    Canvas canvas,
    double ax,
    double ay,
    double bx,
    double by,
    double cx,
    double cy,
    double dx,
    double dy,
    Color color,
  ) {
    if (_count == _most) flush(canvas);
    final p = _count * 8;
    _at
      ..[p] = ax
      ..[p + 1] = ay
      ..[p + 2] = bx
      ..[p + 3] = by
      ..[p + 4] = cx
      ..[p + 5] = cy
      ..[p + 6] = dx
      ..[p + 7] = dy;
    final argb = color.toARGB32();
    final c = _count * 4;
    _colors
      ..[c] = argb
      ..[c + 1] = argb
      ..[c + 2] = argb
      ..[c + 3] = argb;
    _count++;
  }

  void flush(Canvas canvas) {
    if (_count == 0) return;
    final v = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_at, 0, _count * 8),
      colors: Int32List.sublistView(_colors, 0, _count * 4),
      indices: Uint16List.sublistView(_indices, 0, _count * 6),
    );
    canvas.drawVertices(v, BlendMode.dst, _paint);
    v.dispose();
    _count = 0;
  }
}
