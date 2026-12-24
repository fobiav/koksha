import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

/// Tools for drawing over a shared screen and on the common board.
enum DrawTool { move, pen, marker, laser, line, curve, poly, arrow, rect, ellipse, text, image, eraser }

/// Pen colours (ARGB). Everyone in the call sees the same drawing, so the
/// colours do not depend on the theme.
const drawPalette = <int>[
  0xFFFF3B5C, 0xFFFF9F0A, 0xFFFFD60A, 0xFF32D74B, //
  0xFF0A84FF, 0xFFBF5AF2, 0xFFFFFFFF, 0xFF111111,
];

/// Fonts for text on the board: present in any Windows, with fallbacks next to
/// them.
enum DrawFont {
  sans(['Segoe UI']),
  round(['Trebuchet MS', 'Segoe UI']),
  serif(['Georgia', 'Times New Roman']),
  mono(['Consolas', 'Courier New']),
  hand(['Segoe Print', 'Comic Sans MS']),
  poster(['Impact', 'Arial Black']);

  const DrawFont(this.families);

  final List<String> families;
}

/// Board pattern.
enum DrawPattern { none, dots, grid, lines }

/// Board background. By default a dark green "blackboard".
class DrawBackground {
  const DrawBackground({this.color = 0xFF1F3B2D, this.pattern = DrawPattern.dots});

  final int color;
  final DrawPattern pattern;

  static const presets = <int>[
    0xFFFFFFFF, 0xFFF4F1E8, 0xFFE6E8EB, 0xFF9AA1A9, //
    0xFF2B2F36, 0xFF111317, 0xFF1F3B2D, 0xFF1D2B45,
  ];

  @override
  bool operator ==(Object other) => other is DrawBackground && other.color == color && other.pattern == pattern;

  @override
  int get hashCode => Object.hash(color, pattern);
}

/// A readable colour over [color]: black or white.
int drawInkOn(int color) {
  final r = (color >> 16) & 0xFF, g = (color >> 8) & 0xFF, b = color & 0xFF;
  return (r * 299 + g * 587 + b * 114) / 1000 > 150 ? 0xFF111111 : 0xFFFFFFFF;
}

/// Look of text on the board.
class DrawTextStyle {
  const DrawTextStyle({this.font = DrawFont.sans, this.size = 28, this.bold = true, this.background});

  final DrawFont font;

  /// In thousandths of the canvas width.
  final double size;
  final bool bold;

  /// Plate under the text (ARGB); `null` for none.
  final int? background;

  DrawTextStyle copyWith({DrawFont? font, double? size, bool? bold, int? Function()? background}) => DrawTextStyle(
    font: font ?? this.font,
    size: size ?? this.size,
    bold: bold ?? this.bold,
    background: background != null ? background() : this.background,
  );

  @override
  bool operator ==(Object other) =>
      other is DrawTextStyle &&
      other.font == font &&
      other.size == size &&
      other.bold == bold &&
      other.background == background;

  @override
  int get hashCode => Object.hash(font, size, bold, background);

  Map<String, Object?> toJson() => {'f': font.name, 'z': size, 'b': bold, 'bg': background};

  static DrawTextStyle fromJson(Map<String, Object?> j) => DrawTextStyle(
    font: DrawFont.values.where((f) => f.name == j['f']).firstOrNull ?? DrawFont.sans,
    size: ((j['z'] as num?)?.toDouble() ?? 28).clamp(6, 300),
    bold: j['b'] == true,
    background: (j['bg'] as num?)?.toInt(),
  );
}

/// Something drawn: a line, shape, text or picture. Points are fractions of the
/// canvas (0…1), thickness and text size are thousandths of its width, so the
/// drawing looks the same at any window size.
@immutable
class DrawStroke {
  const DrawStroke({
    required this.id,
    required this.author,
    required this.tool,
    required this.color,
    required this.width,
    required this.points,
    this.alpha = 1,
    this.done = true,
    this.locked = false,
    this.tail = 200,
    this.text = '',
    this.style = const DrawTextStyle(),
    this.file,
    this.fade = 0,
  });

  final String id;

  /// `address|device` of the author.
  final String author;
  final DrawTool tool;
  final int color;
  final double width;
  final List<Offset> points;
  final double alpha;

  /// Finished (otherwise points are still being added).
  final bool done;

  /// Locked: lies under the rest, does not move, the eraser does not take it.
  final bool locked;

  /// Pointer trail, ms.
  final int tail;

  final String text;
  final DrawTextStyle style;

  /// A picture: an attachment the others download (an opaque string).
  final String? file;

  /// How long it stays after it is finished, ms; 0: until erased.
  final int fade;

  /// Text and pictures: a box, not a line.
  bool get isObject => tool == DrawTool.text || tool == DrawTool.image;

  DrawStroke copyWith({
    int? color,
    double? width,
    List<Offset>? points,
    double? alpha,
    bool? done,
    bool? locked,
    String? text,
    DrawTextStyle? style,
    String? file,
    int? fade,
  }) => DrawStroke(
    id: id,
    author: author,
    tool: tool,
    width: width ?? this.width,
    tail: tail,
    color: color ?? this.color,
    points: points ?? this.points,
    alpha: alpha ?? this.alpha,
    done: done ?? this.done,
    locked: locked ?? this.locked,
    text: text ?? this.text,
    style: style ?? this.style,
    file: file ?? this.file,
    fade: fade ?? this.fade,
  );

  /// A message to the others: points from [from] up to [to].
  Map<String, Object?> toJson({int from = 0, int? to}) => {
    'id': id,
    'tool': tool.name,
    'c': color,
    'w': width,
    'a': alpha,
    'from': from,
    'p': encodePoints(points.sublist(from, to == null ? null : min(to, points.length))),
    'done': done && (to == null || to >= points.length),
    if (locked) 'lk': true,
    if (tool == DrawTool.laser) 'tl': tail,
    if (tool == DrawTool.text) ...{'x': text, 's': style.toJson()},
    'u': ?file,
    if (fade > 0) 'fd': fade,
  };

  /// [before] is what already came under this `id`: new points go after it.
  static DrawStroke? fromJson(Map<String, Object?> j, String author, {DrawStroke? before}) {
    final tool = DrawTool.values.where((t) => t.name == j['tool']).firstOrNull;
    final id = j['id'];
    final points = decodePoints(j['p']);
    if (tool == null || tool == DrawTool.move || points == null || id is! String) return null;
    final from = (j['from'] as num?)?.toInt() ?? 0;
    final kept = before?.points ?? const <Offset>[];
    final all = [...kept.take(from), ...points];
    if (all.isEmpty) return null;
    final text = j['x'] is String ? j['x']! as String : '';
    final style = j['s'];
    return DrawStroke(
      id: id,
      author: before?.author ?? author,
      tool: tool,
      color: (j['c'] as num?)?.toInt() ?? drawPalette.first,
      width: ((j['w'] as num?)?.toDouble() ?? 4).clamp(1, 60),
      alpha: ((j['a'] as num?)?.toDouble() ?? 1).clamp(0.05, 1),
      points: all,
      done: j['done'] == true,
      locked: j['lk'] == true,
      tail: ((j['tl'] as num?)?.toInt() ?? 200).clamp(100, 5000),
      text: text.length > textLimit ? text.substring(0, textLimit) : text,
      style: style is Map<String, Object?> ? DrawTextStyle.fromJson(style) : const DrawTextStyle(),
      file: j['u'] as String?,
      fade: ((j['fd'] as num?)?.toInt() ?? 0).clamp(0, 600000),
    );
  }

  static const textLimit = 300;

  /// The precision is one ten-thousandth: less than a pixel on a 4K screen.
  static List<int> encodePoints(List<Offset> points) => [
    for (final o in points) ...[(o.dx * 10000).round(), (o.dy * 10000).round()],
  ];

  static List<Offset>? decodePoints(Object? p) {
    if (p is! List || p.any((v) => v is! num)) return null;
    return [for (var i = 0; i + 1 < p.length; i += 2) Offset((p[i] as num) / 10000, (p[i + 1] as num) / 10000)];
  }
}

/// One board: drawings in order, background, pictures. It changes dozens of
/// times a second while someone draws, so the canvas listens to it directly
/// instead of being rebuilt with the whole call screen.
class DrawBoard extends ChangeNotifier {
  final List<DrawStroke> _strokes = [];

  /// Everything drawn; change it only through the methods.
  List<DrawStroke> get strokes => _strokes;

  DrawBackground? _background;
  DrawBackground get background => _background ?? const DrawBackground();

  /// The background was changed (a newcomer must get it).
  bool get backgroundChosen => _background != null;

  set background(DrawBackground v) {
    _background = v;
    notifyListeners();
  }

  /// Pictures by stroke `id`.
  final Map<String, ui.Image> images = {};

  /// When every pointer point arrived and when a drawing last changed.
  final Map<String, List<int>> laserTimes = {};
  final Map<String, int> touched = {};

  /// When disappearing drawings are gone.
  final Map<String, int> _until = {};
  Timer? _fade;

  /// How long the disappearing itself takes, ms.
  static const _vanish = 500;

  /// A drawing has disappeared by itself.
  void Function(DrawStroke s)? onGone;

  /// Grows with any change of finished items: the canvas knows by it that the
  /// remembered picture must be redrawn.
  int revision = 0;

  static final _clock = Stopwatch()..start();
  static int now() => _clock.elapsedMilliseconds;

  bool get isEmpty => _strokes.isEmpty;

  DrawStroke? find(String id) => _strokes.where((s) => s.id == id).firstOrNull;

  /// Add or replace (by `id`).
  void put(DrawStroke s, {int? index}) {
    final i = _strokes.indexWhere((x) => x.id == s.id);
    final before = i < 0 ? null : _strokes[i];
    if (i >= 0) {
      _strokes[i] = s;
    } else {
      _strokes.insert(min(index ?? _strokes.length, _strokes.length), s);
    }
    touched[s.id] = now();
    if (s.tool == DrawTool.laser) {
      final times = laserTimes.putIfAbsent(s.id, () => []);
      final fresh = s.points.length - times.length;
      // Points arrive in batches every 40 ms: spread their time over the batch,
      // so the trail fades smoothly.
      for (var k = 0; k < fresh; k++) {
        times.add(now() - (fresh == 1 ? 0 : 40 * (fresh - 1 - k) ~/ fresh));
      }
    }
    if (s.done && s.fade > 0 && !_until.containsKey(s.id)) {
      _until[s.id] = now() + s.fade;
      _scheduleFade();
    }
    if (s.done || (before?.done ?? false)) revision++;
    notifyListeners();
  }

  /// Remove; returns the position it had (`-1` if there was none).
  int remove(String id) {
    final i = _strokes.indexWhere((s) => s.id == id);
    if (i < 0) return -1;
    _forget(_strokes.removeAt(i));
    revision++;
    notifyListeners();
    return i;
  }

  void clear() {
    // Pictures stay: clearing can be undone.
    _strokes.clear();
    laserTimes.clear();
    touched.clear();
    _until.clear();
    _fade?.cancel();
    revision++;
    notifyListeners();
  }

  void setImage(String id, ui.Image image) {
    images[id] = image;
    revision++;
    notifyListeners();
  }

  void _forget(DrawStroke s) {
    laserTimes.remove(s.id);
    touched.remove(s.id);
    _until.remove(s.id);
  }

  /// Everything is over with this board: unlike [clear], nothing can be returned.
  void reset() {
    _background = null;
    final old = [...images.values];
    images.clear();
    clear();
    // The canvas may still draw them in this frame.
    Timer.run(() {
      for (final i in old) {
        i.dispose();
      }
    });
  }

  /// How long a disappearing drawing still has, ms; `null` if it stays.
  int? left(String id) => _until[id] == null ? null : max(1, _until[id]! - now());

  /// Visibility of a drawing: less than 1 while it disappears.
  double opacity(DrawStroke s) {
    final until = _until[s.id];
    return until == null ? 1 : ((until - now()) / _vanish).clamp(0, 1).toDouble();
  }

  void _scheduleFade() {
    _fade?.cancel();
    if (_until.isEmpty) return;
    final first = _until.values.reduce(min) - _vanish - now();
    _fade = Timer(Duration(milliseconds: max(33, first)), () {
      final gone = [
        for (final s in _strokes)
          if ((_until[s.id] ?? now() + 1) <= now()) s,
      ];
      for (final s in gone) {
        _strokes.remove(s);
        _forget(s);
      }
      revision++;
      notifyListeners();
      gone.forEach(onGone ?? (_) {});
      _scheduleFade();
    });
  }

  /// Whether the pointer trail has faded.
  bool faded(DrawStroke s) =>
      s.tool == DrawTool.laser && s.done && now() - (laserTimes[s.id]?.lastOrNull ?? 0) > s.tail + 50;

  /// There is a pointer: its trail must be redrawn even without new points.
  bool get fading => _strokes.any((s) => s.tool == DrawTool.laser);

  /// Remove faded pointers (called by the canvas without a notification: it is
  /// already drawing).
  void dropFaded() => _strokes.removeWhere((s) {
    if (!faded(s)) return false;
    _forget(s);
    return true;
  });

  @override
  void dispose() {
    _fade?.cancel();
    for (final i in images.values) {
      i.dispose();
    }
    super.dispose();
  }
}
