import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart' show emojiFont;
import 'draw_model.dart';
import 'draw_smooth.dart';

Offset _at(Offset p, Size s) => Offset(p.dx * s.width, p.dy * s.height);

TextPainter _textPainter(DrawStroke s, Size size) {
  final fs = max(6.0, s.style.size * size.width / 1000);
  final bg = s.style.background;
  final shadow = drawInkOn(s.color) == 0xFFFFFFFF ? const Color(0x80FFFFFF) : const Color(0x99000000);
  return TextPainter(
    text: TextSpan(
      text: s.text,
      style: drawTextStyle(s.style, s.color, fs).copyWith(
        // Without a plate, a light shadow, so the text is readable on any
        // picture.
        shadows: bg == null ? [Shadow(color: shadow, blurRadius: max(2, fs * 0.12))] : null,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
}

/// Look of text on the board and in the field where it is typed.
TextStyle drawTextStyle(DrawTextStyle style, int color, double size) => TextStyle(
  color: Color(style.background != null && style.background == color ? drawInkOn(color) : color),
  fontFamily: style.font.families.first,
  fontFamilyFallback: [...style.font.families.skip(1), emojiFont],
  fontSize: size,
  height: 1.25,
  fontWeight: style.bold ? FontWeight.w700 : FontWeight.w400,
);

/// Places along a line or outline, a few pixels apart.
Iterable<Offset> _along(DrawStroke s, Size size) sync* {
  final path = _path(s, size, _widthOf(s, size));
  if (path == null) {
    yield _at(s.points.first, size);
    return;
  }
  for (final m in path.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += 4) {
      yield m.getTangentForOffset(d)!.position;
    }
    yield m.getTangentForOffset(m.length)!.position;
  }
}

double _widthOf(DrawStroke s, Size size) =>
    max(1.0, s.width * size.width / 1000) * (s.tool == DrawTool.marker || s.tool == DrawTool.eraser ? 3 : 1);

/// The topmost drawing under the mouse; a line is taken by the line itself.
DrawStroke? drawingAt(DrawBoard board, Offset at, Size size) => board.strokes.reversed.where((s) {
  if (!s.done || s.tool == DrawTool.eraser || s.tool == DrawTool.laser) return false;
  if (s.isObject) return drawObjectRect(s, size).contains(at);
  final reach = max(8.0, _widthOf(s, size) / 2 + 3);
  return _along(s, size).any((p) => (p - at).distance <= reach);
}).firstOrNull;

/// Place of a drawing in canvas pixels.
Rect drawObjectRect(DrawStroke s, Size size) {
  if (!s.isObject) {
    final points = _along(s, size);
    var r = Rect.fromPoints(points.first, points.first);
    for (final p in points) {
      r = r.expandToInclude(Rect.fromPoints(p, p));
    }
    return r.inflate(_widthOf(s, size) / 2);
  }
  if (s.tool == DrawTool.text) {
    final painter = _textPainter(s, size);
    final pad = _textPad(s, size);
    final r = _at(s.points.first, size) & Size(painter.width + pad * 2, painter.height + pad * 2);
    painter.dispose();
    return r;
  }
  return Rect.fromPoints(_at(s.points.first, size), _at(s.points.last, size));
}

double _textPad(DrawStroke s, Size size) =>
    s.style.background == null ? 0 : max(6.0, s.style.size * size.width / 1000) * 0.4;

/// A drawing resized so that its lower right corner goes to [to] (fractions of the canvas); along the
/// diagonal, proportions are kept.
DrawStroke resizedDrawing(DrawStroke s, Offset to, Size size) {
  Offset norm(Offset p) => Offset(p.dx / size.width, p.dy / size.height);
  final r = drawObjectRect(s, size);
  final at = _at(to, size);
  final k = max(0.1, max((at.dx - r.left) / max(1, r.width), (at.dy - r.top) / max(1, r.height)));
  if (s.tool == DrawTool.text) {
    return s.copyWith(style: s.style.copyWith(size: (s.style.size * k).clamp(6, 300).roundToDouble()));
  }
  final from = norm(r.topLeft);
  if (!s.isObject) return s.copyWith(points: [for (final o in s.points) from + (o - from) * k]);
  return s.copyWith(points: [from, norm(r.topLeft + (r.bottomRight - r.topLeft) * k)]);
}

DrawStroke movedDrawing(DrawStroke s, Offset by) => s.copyWith(points: [for (final o in s.points) o + by]);

/// Whether a drawing is where it was and of the same size.
bool sameDrawingPlace(DrawStroke a, DrawStroke b) =>
    a.style.size == b.style.size && a.points.first == b.points.first && a.points.last == b.points.last;

/// Corners of a picture of a third of the canvas with its centre at [center] (fractions).
List<Offset> pictureCorners(ui.Image image, Offset center, Size size) {
  // Height as a fraction for a width as a fraction.
  double heightOf(double w) => w * size.width * image.height / image.width / size.height;
  var w = 0.33;
  if (heightOf(w) > 0.9) w *= 0.9 / heightOf(w);
  final h = heightOf(w);
  final c = Offset(center.dx.clamp(w / 2, 1 - w / 2), center.dy.clamp(h / 2, 1 - h / 2));
  final r = Rect.fromCenter(center: c, width: w, height: h);
  return [r.topLeft, r.bottomRight];
}

/// Draw a board: locked items at the bottom, the rest above them (the eraser
/// erases only that), pointers on top.
///
/// Finished items are drawn once and remembered in [DrawCache]: every frame
/// redraws only what is being drawn now.
void paintBoard(
  Canvas canvas,
  Size size,
  DrawBoard board, {
  DrawCache? cache,
  bool shadows = true,
  DrawStroke? hidden,
}) {
  final open = board.strokes.indexWhere((s) => !s.done && !s.locked && s.tool != DrawTool.laser);
  final ready = open < 0 ? board.strokes : board.strokes.take(open);
  void done(Canvas c, {required bool locked}) {
    for (final s in ready) {
      if (s.id == hidden?.id || s.tool == DrawTool.laser || s.locked != locked) continue;
      final seen = board.opacity(s);
      if (seen == 0) continue;
      paintStroke(
        c,
        size,
        seen == 1 ? s : s.copyWith(alpha: s.alpha * seen),
        image: board.images[s.id],
        shadow: shadows,
      );
    }
  }

  final erased = board.strokes.any((s) => s.tool == DrawTool.eraser);
  if (cache == null) {
    done(canvas, locked: true);
    if (erased) canvas.saveLayer(Offset.zero & size, Paint());
    done(canvas, locked: false);
  } else {
    cache.refresh(size, (board.revision, open, hidden?.id), done);
    canvas.drawPicture(cache.locked!);
    if (erased) canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawPicture(cache.free!);
  }
  if (open >= 0) {
    for (final s in board.strokes.skip(open)) {
      if (s.tool == DrawTool.laser || s.id == hidden?.id) continue;
      paintStroke(canvas, size, s, image: board.images[s.id], shadow: shadows);
    }
  }
  if (erased) canvas.restore();
  for (final s in board.strokes) {
    if (s.tool == DrawTool.laser) _paintLaser(canvas, size, s, board.laserTimes[s.id] ?? const []);
  }
}

/// The remembered picture of finished items.
class DrawCache {
  ui.Picture? locked;
  ui.Picture? free;
  Object? _key;

  void refresh(Size size, Object key, void Function(Canvas c, {required bool locked}) draw) {
    final k = (size, key);
    if (k == _key) return;
    _key = k;
    dispose();
    ui.Picture record({required bool locked}) {
      final recorder = ui.PictureRecorder();
      draw(Canvas(recorder), locked: locked);
      return recorder.endRecording();
    }

    locked = record(locked: true);
    free = record(locked: false);
  }

  void dispose() {
    locked?.dispose();
    free?.dispose();
    locked = free = null;
  }
}

void paintStroke(Canvas canvas, Size size, DrawStroke s, {ui.Image? image, bool shadow = true}) {
  switch (s.tool) {
    case DrawTool.text:
      return _paintText(canvas, size, s);
    case DrawTool.image:
      return _paintImage(canvas, size, s, image);
    case DrawTool.laser || DrawTool.move:
      return;
    default:
  }
  final marker = s.tool == DrawTool.marker;
  final eraser = s.tool == DrawTool.eraser;
  final width = _widthOf(s, size);
  final paint = Paint()
    ..color = Color(s.color).withValues(alpha: eraser ? 1 : s.alpha * (marker ? 0.45 : 1))
    ..blendMode = eraser ? BlendMode.dstOut : BlendMode.srcOver
    ..strokeWidth = width
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final path = _path(s, size, width);
  if (path == null) {
    canvas.drawCircle(_at(s.points.first, size), width / 2, paint..style = PaintingStyle.fill);
    return;
  }
  if (shadow && !marker && !eraser) {
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF000000).withValues(alpha: 0.35 * s.alpha)
        ..strokeWidth = width
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
    );
  }
  canvas.drawPath(path, paint);
}

/// A line or shape; `null` for a single point.
Path? _path(DrawStroke s, Size size, double width) {
  final pts = [for (final p in s.points) _at(p, size)];
  final a = pts.first;
  final b = pts.last;
  final path = Path();
  switch (s.tool) {
    case DrawTool.rect:
      return path..addRect(Rect.fromPoints(a, b));
    case DrawTool.ellipse:
      return path..addOval(Rect.fromPoints(a, b));
    case DrawTool.line || DrawTool.arrow:
      path
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
      if (s.tool == DrawTool.arrow) {
        final angle = (b - a).direction;
        final head = max(10.0, width * 3.5);
        for (final side in const [-0.45, 0.45]) {
          final end = b - Offset.fromDirection(angle + side, head);
          path
            ..moveTo(b.dx, b.dy)
            ..lineTo(end.dx, end.dy);
        }
      }
      return path;
    // Start, end and bend point.
    case DrawTool.curve when pts.length >= 3:
      return path
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(pts[2].dx, pts[2].dy, pts[1].dx, pts[1].dy);
    case DrawTool.poly:
      if (pts.length < 2) return null;
      return path..addPolygon(pts, false);
    default:
      if (pts.length < 2) return null;
      return smoothPath(smoothLine(pts, size.width));
  }
}

void _paintText(Canvas canvas, Size size, DrawStroke s) {
  if (s.text.isEmpty) return;
  final painter = _textPainter(s, size);
  final pad = _textPad(s, size);
  final at = _at(s.points.first, size);
  final box = at & Size(painter.width + pad * 2, painter.height + pad * 2);
  if (s.alpha < 1) canvas.saveLayer(box.inflate(8), Paint()..color = Color.fromRGBO(0, 0, 0, s.alpha));
  if (s.style.background case final bg?) {
    final shape = RRect.fromRectAndRadius(box, Radius.circular(min(10, box.height * 0.2)));
    canvas
      ..drawRRect(
        shape,
        Paint()
          ..color = const Color(0x4D000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawRRect(shape, Paint()..color = Color(bg));
  }
  painter.paint(canvas, at + Offset(pad, pad));
  if (s.alpha < 1) canvas.restore();
  painter.dispose();
}

void _paintImage(Canvas canvas, Size size, DrawStroke s, ui.Image? image) {
  final box = Rect.fromPoints(_at(s.points.first, size), _at(s.points.last, size));
  if (!s.done || image == null) {
    canvas.drawRect(
      box,
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }
  if (image == null || box.shortestSide < 2) return;
  paintImage(
    canvas: canvas,
    rect: box,
    image: image,
    fit: BoxFit.contain,
    opacity: s.alpha,
    filterQuality: FilterQuality.medium,
  );
}

/// The pointer: a dot with a trail of points younger than `tail`; the older a part, the thinner.
void _paintLaser(Canvas canvas, Size size, DrawStroke s, List<int> times) {
  final now = DrawBoard.now();
  final n = min(s.points.length, times.length);
  if (n == 0 || (s.done && now - times[n - 1] > s.tail)) return;
  var start = 0;
  while (start < n - 1 && now - times[start] > s.tail) {
    start++;
  }
  final w = max(2.0, s.width * size.width / 1000 * 1.6);
  final pts = [for (var i = start; i < n; i++) _at(s.points[i], size)];
  double half(int i) => w / 2 * (1 - (now - times[start + i]) / s.tail).clamp(0.0, 1.0);
  // Between the points the line goes as a smooth curve, in short steps.
  final line = <(Offset, double)>[(pts.first, half(0))];
  for (var i = 1; i < pts.length; i++) {
    final from = line.last.$1, by = pts[i - 1], to = i == pts.length - 1 ? pts[i] : (by + pts[i]) / 2;
    final steps = ((to - from).distance / 4).ceil().clamp(1, 24);
    for (var k = 1; k <= steps; k++) {
      final v = k / steps;
      line.add((
        from * ((1 - v) * (1 - v)) + by * (2 * v * (1 - v)) + to * (v * v),
        half(i - 1) + (half(i) - half(i - 1)) * v,
      ));
    }
  }
  final dot = !s.done || now - times[n - 1] < 120;
  // One shape, so nothing in it lies over itself, however sharply the line turns.
  Path shape(double wider, double end) {
    final path = Path();
    void round(Offset at, double r) => path.addOval(Rect.fromCircle(center: at, radius: r));
    for (final (i, (at, r)) in line.indexed) {
      if (r > 0) round(at, r * wider);
      if (i == 0) continue;
      final (before, r0) = line[i - 1];
      final way = at - before;
      if (way.distance == 0) continue;
      final side = Offset(-way.dy, way.dx) / way.distance * wider;
      path.addPolygon([before - side * r0, at - side * r, at + side * r, before + side * r0], true);
    }
    if (dot) round(pts.last, end);
    return path;
  }

  final color = Color(s.color);
  canvas
    ..drawPath(
      shape(2, w * 1.2),
      Paint()
        ..color = color.withValues(alpha: 0.4)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.6),
    )
    ..drawPath(shape(1, w * 0.8), Paint()..color = color);
  if (dot) canvas.drawCircle(pts.last, w * 0.45, Paint()..color = const Color(0xFFFFFFFF));
}

/// Proportions of the common board.
const boardAspect = 16 / 9;

/// Board background: the colour and a pattern slightly lighter or darker than
/// it. The pattern grows with the board, like the drawing.
void paintDrawBackground(Canvas canvas, Size size, DrawBackground bg) {
  canvas.drawRect(Offset.zero & size, Paint()..color = Color(bg.color));
  final k = size.width / 1100;
  final ink = Paint()
    ..color = drawInkOn(bg.color) == 0xFF111111 ? const Color(0x18000000) : const Color(0x1CFFFFFF)
    ..strokeWidth = max(0.6, k);
  switch (bg.pattern) {
    case DrawPattern.none:
      break;
    case DrawPattern.dots:
      ink
        ..strokeWidth = 2.4 * k
        ..strokeCap = StrokeCap.round;
      canvas.drawPoints(ui.PointMode.points, [
        for (var y = 11 * k; y < size.height; y += 22 * k)
          for (var x = 11 * k; x < size.width; x += 22 * k) Offset(x, y),
      ], ink);
    case DrawPattern.grid:
      for (var x = 12 * k; x < size.width; x += 24 * k) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), ink);
      }
      for (var y = 12 * k; y < size.height; y += 24 * k) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), ink);
      }
    case DrawPattern.lines:
      for (var y = 14 * k; y < size.height; y += 28 * k) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), ink);
      }
  }
}

/// The author's name at the tip of the line while they draw it.
void paintDrawAuthor(Canvas canvas, Size size, DrawStroke s, String name) {
  final at = _at(s.points.last, size) + const Offset(8, 8);
  final painter = TextPainter(
    text: TextSpan(
      text: name,
      style: TextStyle(color: Color(drawInkOn(s.color)), fontSize: 12, fontWeight: FontWeight.w600, height: 1.2),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout(maxWidth: 200);
  canvas.drawRect(at & Size(painter.width + 10, 18), Paint()..color = Color(s.color));
  painter
    ..paint(canvas, at + const Offset(5, 1.5))
    ..dispose();
}

/// The drawing as a picture: on the board background or over a stream frame.
///
/// Without either, only the drawing itself on a transparent background.
Future<ui.Image> renderBoard(DrawBoard board, Size size, {bool background = false, ui.Image? under}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (background) paintDrawBackground(canvas, size, board.background);
  if (under != null) {
    paintImage(canvas: canvas, rect: Offset.zero & size, image: under, fit: BoxFit.fill);
  }
  paintBoard(canvas, size, board, shadows: !background);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(size.width.round(), size.height.round());
  } finally {
    picture.dispose();
  }
}

/// Draws a board outside the app window piece by piece: every call gives only the part that has
/// changed since the previous one, so a moving pointer costs little on any screen.
class BoardPatches {
  BoardPatches(this.board, this.size);

  final DrawBoard board;
  final Size size;

  /// Radius of the handle that resizes the selected drawing, at its lower right corner.
  static const knob = 9.0;

  final _known = <String, (DrawStroke, double, bool, Rect)>{};
  Rect? _frame;
  bool _locked = false;

  /// Nothing is drawn now.
  bool get empty => board.strokes.isEmpty;

  Rect _box(DrawStroke s, {int from = 0}) {
    if (s.isObject) return drawObjectRect(s, size).inflate(12);
    final pts = [for (final p in s.points.skip(from)) _at(p, size)];
    var r = Rect.fromPoints(pts.first, pts.first);
    for (final p in pts) {
      r = r.expandToInclude(Rect.fromPoints(p, p));
    }
    // Margin for thickness, arrowhead, glow and smoothing.
    return r.inflate(16 + s.width * size.width / 250);
  }

  Rect _laser(DrawStroke s) {
    final times = board.laserTimes[s.id] ?? const [];
    final now = DrawBoard.now();
    var from = 0;
    while (from < min(times.length, s.points.length) - 1 && now - times[from] > s.tail) {
      from++;
    }
    return _box(s, from: max(0, from - 1));
  }

  /// Where the picture differs from the last time.
  Rect? _changed(Rect? frame, {bool again = false}) {
    Rect? dirty;
    void add(Rect? r) => dirty = r == null ? dirty : (dirty?.expandToInclude(r) ?? r);
    final seen = <String>{};
    for (final s in board.strokes) {
      seen.add(s.id);
      final before = _known[s.id];
      final (alpha, image) = (board.opacity(s), board.images.containsKey(s.id));
      final laser = s.tool == DrawTool.laser;
      if (!laser && before != null && identical(before.$1, s) && before.$2 == alpha && before.$3 == image) continue;
      final box = laser ? _laser(s) : _box(s);
      final old = before?.$1;
      if (!laser && old != null && !old.done && s.points.length > old.points.length && _grows(s.tool)) {
        // Only the end of a line has grown; smoothing touches a little of what was before.
        add(_box(s, from: max(0, old.points.length - 24)).inflate(size.width * 0.01));
      } else {
        add(before?.$4);
        add(box);
      }
      _known[s.id] = (s, alpha, image, box);
    }
    for (final id in _known.keys.where((id) => !seen.contains(id)).toList()) {
      add(_known.remove(id)!.$4);
    }
    if (frame != _frame || again) {
      add(_frame?.inflate(knob + 3));
      add(frame?.inflate(knob + 3));
      _frame = frame;
    }
    return dirty;
  }

  static bool _grows(DrawTool t) => t == DrawTool.pen || t == DrawTool.marker || t == DrawTool.eraser;

  /// The changed part and its top left corner, `null` if there is none. [selected]: the drawing in a
  /// frame.
  Future<(ui.Image, Offset)?> next({DrawStroke? selected}) async {
    final frame = selected == null ? null : drawObjectRect(selected, size).inflate(4);
    final locked = selected?.locked ?? false;
    final relocked = locked != _locked;
    _locked = locked;
    final part = _changed(frame, again: relocked)?.intersect(Offset.zero & size);
    if (part == null || part.width < 1 || part.height < 1) return null;
    final at = Offset(part.left.floorToDouble(), part.top.floorToDouble());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..translate(-at.dx, -at.dy);
    paintBoard(canvas, size, board);
    if (frame != null) {
      final color = locked ? const Color(0xFFFF9F0A) : const Color(0xFF0A84FF);
      Paint line(Color c) => Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawRect(frame, line(color));
      if (!locked) {
        canvas
          ..drawCircle(frame.bottomRight, knob, Paint()..color = color)
          ..drawCircle(frame.bottomRight, knob, line(const Color(0xFFFFFFFF)));
      }
    }
    final picture = recorder.endRecording();
    try {
      final right = min(size.width, part.right.ceilToDouble());
      final bottom = min(size.height, part.bottom.ceilToDouble());
      return (await picture.toImage((right - at.dx).ceil(), (bottom - at.dy).ceil()), at);
    } finally {
      picture.dispose();
    }
  }
}
