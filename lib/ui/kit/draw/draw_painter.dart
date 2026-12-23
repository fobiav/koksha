import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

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
  fontFamilyFallback: style.font.families.skip(1).toList(),
  fontSize: size,
  height: 1.25,
  fontWeight: style.bold ? FontWeight.w700 : FontWeight.w400,
);

/// Place of a text or picture in canvas pixels.
Rect drawObjectRect(DrawStroke s, Size size) {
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
      if (s.id == hidden?.id || s.tool == DrawTool.laser || (s.isObject && s.locked) != locked) continue;
      paintStroke(c, size, s, image: board.images[s.id], shadow: shadows);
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
  final width = max(1.0, s.width * size.width / 1000) * (marker || eraser ? 3 : 1);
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

/// The pointer: a trail of points younger than `tail`; older parts are thinner
/// and more transparent, with a bright dot at the end.
void _paintLaser(Canvas canvas, Size size, DrawStroke s, List<int> times) {
  final now = DrawBoard.now();
  final n = min(s.points.length, times.length);
  if (n == 0 || (s.done && now - times[n - 1] > s.tail)) return;
  var start = 0;
  while (start < n - 1 && now - times[start] > s.tail) {
    start++;
  }
  final w = max(2.0, s.width * size.width / 1000 * 1.6);
  final color = Color(s.color);
  final pts = [for (final p in s.points.take(n)) _at(p, size)];
  Offset joint(int i) => i <= start ? pts[start] : (pts[i - 1] + pts[i]) / 2;
  // A wide soft glow, then the line itself.
  for (final (scale, alpha) in const [(2.6, 0.22), (1.0, 1.0)]) {
    for (var i = start + 1; i < n; i++) {
      final age = ((now - times[i]) / s.tail).clamp(0.0, 1.0);
      final from = joint(i - 1);
      final to = i == n - 1 ? pts[i] : joint(i);
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(pts[i - 1].dx, pts[i - 1].dy, to.dx, to.dy),
        Paint()
          ..color = color.withValues(alpha: alpha * (1 - age))
          ..strokeWidth = w * scale * (0.35 + 0.65 * (1 - age))
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.butt,
      );
    }
  }
  if (!s.done || now - times[n - 1] < 120) {
    canvas
      ..drawCircle(pts[n - 1], w * 1.4, Paint()..color = color.withValues(alpha: 0.35))
      ..drawCircle(pts[n - 1], w * 0.8, Paint()..color = color)
      ..drawCircle(pts[n - 1], w * 0.45, Paint()..color = const Color(0xFFFFFFFF));
  }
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

/// Only the part of the canvas where something is drawn, and its top left
/// corner; `null` if there are no drawings. The background is transparent.
Future<(ui.Image, Offset)?> renderBoardPart(DrawBoard board, Size size) async {
  Rect? box;
  for (final s in board.strokes) {
    if (s.tool == DrawTool.eraser) continue;
    final Rect r;
    if (s.isObject) {
      r = drawObjectRect(s, size).inflate(8);
    } else {
      var x0 = double.infinity, y0 = double.infinity, x1 = -double.infinity, y1 = -double.infinity;
      for (final p in s.points) {
        x0 = min(x0, p.dx);
        y0 = min(y0, p.dy);
        x1 = max(x1, p.dx);
        y1 = max(y1, p.dy);
      }
      // Margin for thickness, arrowhead and glow.
      r = Rect.fromPoints(
        _at(Offset(x0, y0), size),
        _at(Offset(x1, y1), size),
      ).inflate(16 + s.width * size.width / 250);
    }
    box = box?.expandToInclude(r) ?? r;
  }
  final part = box?.intersect(Offset.zero & size);
  if (part == null || part.width < 1 || part.height < 1) return null;
  final at = Offset(part.left.floorToDouble(), part.top.floorToDouble());
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..translate(-at.dx, -at.dy);
  paintBoard(canvas, size, board);
  final picture = recorder.endRecording();
  try {
    return (await picture.toImage((part.right - at.dx).ceil(), (part.bottom - at.dy).ceil()), at);
  } finally {
    picture.dispose();
  }
}
