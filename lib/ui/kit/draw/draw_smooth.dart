import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

/// A curve through the middles of segments: no corners at the points.
Path smoothPath(List<Offset> pts) {
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 1; i < pts.length - 1; i++) {
    final mid = (pts[i] + pts[i + 1]) / 2;
    path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
  }
  return path..lineTo(pts.last.dx, pts.last.dy);
}

/// Smoothing step as a fraction of the canvas width and how many times to
/// average neighbours: together they remove mouse tremor smaller than about one
/// hundredth of the canvas.
const _step = 0.002;
const _passes = 12;

/// A hand instead of a mouse: points [pts] (in pixels of a canvas [width] wide)
/// are placed at equal distances on a smooth curve, tremor and pixel steps are
/// averaged out. The ends stay in place.
List<Offset> smoothLine(List<Offset> pts, double width) {
  if (pts.length < 3) return pts;
  final step = max(0.5, width * _step);
  final even = <Offset>[pts.first];
  var last = pts.first;
  var left = step;
  void to(Offset p) {
    var d = (p - last).distance;
    while (d >= left) {
      last += (p - last) * (left / d);
      even.add(last);
      d = (p - last).distance;
      left = step;
    }
    left -= d;
    last = p;
  }

  var from = pts.first;
  for (var i = 1; i < pts.length; i++) {
    final c = pts[i];
    final end = i == pts.length - 1 ? c : (c + pts[i + 1]) / 2;
    final n = max(1, ((c - from).distance + (end - c).distance) ~/ step);
    for (var k = 1; k <= n; k++) {
      final t = k / n;
      to(from * ((1 - t) * (1 - t)) + c * (2 * t * (1 - t)) + end * (t * t));
    }
    from = end;
  }
  if ((even.last - pts.last).distance < step / 2 && even.length > 1) even.removeLast();
  even.add(pts.last);
  final n = even.length;
  if (n < 3) return even;
  var x = Float64List.fromList([for (final p in even) p.dx]);
  var y = Float64List.fromList([for (final p in even) p.dy]);
  var nx = Float64List.fromList(x);
  var ny = Float64List.fromList(y);
  for (var pass = 0; pass < _passes; pass++) {
    for (var i = 1; i < n - 1; i++) {
      nx[i] = (x[i - 1] + 2 * x[i] + x[i + 1]) / 4;
      ny[i] = (y[i - 1] + 2 * y[i] + y[i + 1]) / 4;
    }
    (x, nx) = (nx, x);
    (y, ny) = (ny, y);
  }
  return [for (var i = 0; i < n; i++) Offset(x[i], y[i])];
}
