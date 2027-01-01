import 'dart:async';
import 'dart:ui';

import 'draw_model.dart';

/// What I draw with: tool, colour, thickness and the rest from the drawing
/// panel.
class DrawBrush {
  const DrawBrush({
    this.tool = DrawTool.pen,
    this._line = DrawTool.pen,
    this._shape = DrawTool.arrow,
    this.color = 0xFFFF3B5C,
    this.width = 4,
    this.alpha = 1,
    this.laserWidth = 4,
    this.tail = 200,
    this.text = const DrawTextStyle(),
    this.fades = const {},
  });

  final DrawTool tool;

  /// Tools that share a button of the panel: lines drawn by hand and shapes.
  static const lines = [DrawTool.pen, DrawTool.marker];
  static const shapes = [
    DrawTool.line, DrawTool.arrow, DrawTool.rect, DrawTool.ellipse, DrawTool.curve, DrawTool.poly, //
  ];

  /// What the shared button gives: the last one of its tools.
  DrawTool get line => lines.contains(tool) ? tool : _line;
  DrawTool get shape => shapes.contains(tool) ? tool : _shape;
  final DrawTool _line;
  final DrawTool _shape;

  final int color;

  /// 1…40 in thousandths of the canvas width; the pointer has its own, 1…10.
  final double width;
  final double alpha;
  final double laserWidth;

  /// Pointer trail, ms.
  final int tail;
  final DrawTextStyle text;

  /// Tools whose drawings disappear by themselves, and after how many seconds.
  final Map<DrawTool, int> fades;

  static const fadeDefault = 10;
  static const fadeMax = 60;

  /// Seconds for the chosen tool, 0: its drawings stay.
  int get fade => fades[tool] ?? 0;

  DrawBrush withFade(int seconds) =>
      copyWith(fades: seconds > 0 ? {...fades, tool: seconds} : ({...fades}..remove(tool)));

  /// Whether drawings of the tool can disappear: the pointer always does, and there is nothing to
  /// disappear after the eraser.
  static bool canFade(DrawTool t) => t != DrawTool.move && t != DrawTool.laser && t != DrawTool.eraser;

  DrawBrush copyWith({
    DrawTool? tool,
    int? color,
    double? width,
    double? alpha,
    double? laserWidth,
    int? tail,
    DrawTextStyle? text,
    Map<DrawTool, int>? fades,
  }) => DrawBrush(
    tool: tool ?? this.tool,
    line: line,
    shape: shape,
    color: color ?? this.color,
    width: width ?? this.width,
    alpha: alpha ?? this.alpha,
    laserWidth: laserWidth ?? this.laserWidth,
    tail: tail ?? this.tail,
    text: text ?? this.text,
    fades: fades ?? this.fades,
  );

  Map<String, Object?> toJson() => {
    'tool': tool.name,
    'ln': line.name,
    'sh': shape.name,
    'c': color,
    'w': width,
    'a': alpha,
    'lw': laserWidth,
    'tl': tail,
    's': text.toJson(),
    'fd': {for (final MapEntry(:key, :value) in fades.entries) key.name: value},
  };

  static DrawBrush fromJson(Map<String, Object?> j) {
    const d = DrawBrush();
    final style = j['s'];
    final fades = j['fd'];
    return DrawBrush(
      tool: DrawTool.values.where((t) => t.name == j['tool'] && t != DrawTool.image).firstOrNull ?? d.tool,
      line: lines.where((t) => t.name == j['ln']).firstOrNull ?? d.line,
      shape: shapes.where((t) => t.name == j['sh']).firstOrNull ?? d.shape,
      color: (j['c'] as num?)?.toInt() ?? d.color,
      width: ((j['w'] as num?)?.toDouble() ?? d.width).clamp(1, 40),
      alpha: ((j['a'] as num?)?.toDouble() ?? d.alpha).clamp(0.1, 1),
      laserWidth: ((j['lw'] as num?)?.toDouble() ?? d.laserWidth).clamp(1, 10),
      tail: ((j['tl'] as num?)?.toInt() ?? d.tail).clamp(200, 3000),
      text: style is Map<String, Object?> ? DrawTextStyle.fromJson(style) : d.text,
      fades: {
        if (fades is Map<String, Object?>)
          for (final t in DrawTool.values)
            if (fades[t.name] case final num s when canFade(t)) t: s.toInt().clamp(1, fadeMax),
      },
    );
  }
}

/// What to do with drawings: the canvas only catches the mouse, whoever shows
/// it stores and sends them.
abstract interface class DrawActions {
  /// Author of new drawings.
  String get me;

  String newId();

  /// A drawing was started or continued (`done` when finished).
  void draw(DrawStroke s);

  /// The started one was not needed (a single point instead of a line).
  void discard(String id);

  /// An item is being moved or changed: only on my side so far.
  void preview(DrawStroke s);

  /// An item was changed from [from] to [to].
  void change(DrawStroke from, DrawStroke to);

  void remove(DrawStroke s);
  void undo();

  /// Put the chosen picture here (corners as fractions of the canvas).
  void placeImage(List<Offset> corners);
  void cancelImage();

  /// Paste a picture from the clipboard.
  void pasteImage();
}

/// Keeps a [typed] text; an emptied one goes away. Whether there is something to keep.
bool storeDrawText(DrawStroke s, DrawActions a, DrawBoard board, String typed) {
  final text = typed.trimRight();
  final old = board.find(s.id);
  if (text.trim().isEmpty) {
    if (old != null) a.remove(old);
    return false;
  }
  final now = s.copyWith(text: text, done: true);
  old == null ? a.draw(now) : a.change(old, now);
  return true;
}

/// Drawing lines and shapes with the mouse: points as fractions of the canvas
/// become strokes. Shared by the canvas in the app and drawing right on the own
/// screen.
class DrawPen {
  DrawPen({required this.actions, required this.brush, this.onBend});

  /// `null`: drawing is not possible now.
  final DrawActions? Function() actions;
  final DrawBrush Function() brush;

  /// The curve has been dragged: time to hint that it can be bent.
  final VoidCallback? onBend;

  /// How much the point is pulled to the mouse: less gives a smoother line.
  static const _smooth = 0.4;
  static const _smoothLaser = 0.55;

  DrawStroke? _current;
  Offset _filtered = Offset.zero;
  Offset _raw = Offset.zero;
  bool _bending = false;

  /// A polyline or curve is waiting for more clicks.
  bool get inPath => _current?.tool == DrawTool.poly || _bending;

  void _draw(DrawStroke s) => actions()?.draw(_current = s);

  DrawStroke start(DrawTool tool, List<Offset> points) {
    final b = brush();
    final laser = tool == DrawTool.laser;
    final solid = laser || tool == DrawTool.eraser || tool == DrawTool.image || tool == DrawTool.text;
    return DrawStroke(
      id: actions()!.newId(),
      author: actions()!.me,
      tool: tool,
      color: b.color,
      width: laser ? b.laserWidth : b.width,
      alpha: solid ? 1 : b.alpha,
      tail: b.tail,
      points: points,
      done: false,
      fade: (b.fades[tool] ?? 0) * 1000,
    );
  }

  void down(Offset p) {
    if (actions() == null) return;
    final cur = _current;
    if (cur != null && cur.tool == DrawTool.poly) {
      // Every click puts a point, the line continues from it.
      final pts = [...cur.points]..last = p;
      if ((pts[pts.length - 2] - p).distance > 0.002) pts.add(p);
      return _draw(cur.copyWith(points: pts));
    }
    if (_bending) return finish();
    final tool = brush().tool;
    if (tool == DrawTool.move || tool == DrawTool.text || tool == DrawTool.image) return;
    _filtered = _raw = p;
    _draw(
      start(tool, switch (tool) {
        DrawTool.line || DrawTool.arrow || DrawTool.rect || DrawTool.ellipse || DrawTool.poly => [p, p],
        DrawTool.curve => [p, p, p],
        _ => [p],
      }),
    );
  }

  void move(Offset p) {
    final cur = _current;
    if (cur == null) return;
    switch (cur.tool) {
      case DrawTool.poly:
        _draw(cur.copyWith(points: [...cur.points]..last = p));
      case DrawTool.curve:
        final [a, b, _] = cur.points;
        // Dragging gives a straight line; then the curve goes through the
        // mouse.
        _draw(cur.copyWith(points: _bending ? [a, b, p * 2 - (a + b) / 2] : [a, p, (a + p) / 2]));
      case DrawTool.line || DrawTool.arrow || DrawTool.rect || DrawTool.ellipse:
        _draw(cur.copyWith(points: [cur.points.first, p]));
      default:
        final laser = cur.tool == DrawTool.laser;
        _raw = p;
        _filtered += (p - _filtered) * (cur.tool == DrawTool.eraser ? 1 : (laser ? _smoothLaser : _smooth));
        if ((_filtered - cur.points.last).distance < (laser ? 0.0008 : 0.0012)) return;
        _draw(cur.copyWith(points: [...cur.points, _filtered]));
    }
  }

  void up() {
    final cur = _current;
    if (cur == null || cur.tool == DrawTool.poly) return;
    if (cur.tool == DrawTool.curve) {
      if (_bending) return;
      if ((cur.points[0] - cur.points[1]).distance < 0.004) return finish();
      _bending = true;
      onBend?.call();
      return;
    }
    // Pull the smoothed line up to the place of release.
    final freehand = cur.tool == DrawTool.pen || cur.tool == DrawTool.marker || cur.tool == DrawTool.eraser;
    final tail = freehand && (_raw - cur.points.last).distance > 0.0005;
    _current = null;
    actions()?.draw(cur.copyWith(points: tail ? [...cur.points, _raw] : null, done: true));
  }

  /// Finish what was started: right button, Esc, Enter, double click, another
  /// tool.
  void finish() {
    final cur = _current;
    if (cur == null) return;
    if (cur.tool != DrawTool.poly && cur.tool != DrawTool.curve) return up();
    _current = null;
    _bending = false;
    var pts = cur.points;
    if (cur.tool == DrawTool.poly) {
      // The last point was only following the mouse.
      final set = pts.take(pts.length - 1).toList();
      pts = [
        for (var i = 0; i < set.length; i++)
          if (i == 0 || (set[i] - set[i - 1]).distance > 0.002) set[i],
      ];
    }
    final tiny = pts.length < 2 || (cur.tool == DrawTool.curve && (pts[0] - pts[1]).distance < 0.004);
    final a = actions();
    // The tool may be changed while the screen is being rebuilt: update the
    // drawing afterwards.
    scheduleMicrotask(() => tiny ? a?.discard(cur.id) : a?.draw(cur.copyWith(points: pts, done: true)));
  }

  /// Forget what was started (drawing is no longer possible).
  void drop() {
    _current = null;
    _bending = false;
  }
}
