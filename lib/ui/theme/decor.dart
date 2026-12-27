// Decoration of a look: a picture drawn behind the whole window, lines around
// places and a font of titles. The app itself has none of it; it comes with the
// look of an extension (`app.look`), which only names colours, sizes and places.

import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:material_ui/material_ui.dart';

/// A colour in the JSON of a look: `#RRGGBB` or `#AARRGGBB`.
int? parseThemeColor(Object? v) {
  if (v is! String) return null;
  final hex = v.startsWith('#') ? v.substring(1) : v;
  if (hex.length > 8) return null;
  return int.tryParse(hex.length == 6 ? 'ff$hex' : hex, radix: 16);
}

/// Fonts for titles only: they have one weight.
const appTitleFonts = ['Forum', 'Pacifico'];

enum AppSceneKind { ring, star, drift }

/// One shape behind the window. Places are fractions of the window, sizes are
/// in its points, so shapes keep their form in any window.
@immutable
class AppSceneShape {
  const AppSceneShape({
    required this.kind,
    required this.color,
    this.x = 0.5,
    this.y = 0.5,
    this.size = 100,
    this.width = 2,
    this.shift = 0,
  });

  final AppSceneKind kind;
  final Color color;

  /// The middle of a ring or a star.
  final double x;
  final double y;

  /// The diameter; the height of a drift.
  final double size;

  /// Of the line; a star with 0 is filled.
  final double width;

  /// A drift moved sideways, a fraction of its wave: the second one behind the
  /// first differs from it.
  final double shift;

  @override
  bool operator ==(Object other) =>
      other is AppSceneShape &&
      other.kind == kind &&
      other.color == color &&
      other.x == x &&
      other.y == y &&
      other.size == size &&
      other.width == width &&
      other.shift == shift;

  @override
  int get hashCode => Object.hash(kind, color, x, y, size, width, shift);
}

/// What is behind the whole window: colours from the top left corner to the
/// bottom right one and shapes over them. Panels with transparent colours show
/// it.
@immutable
class AppSceneSpec {
  const AppSceneSpec({required this.colors, this.shapes = const []});

  static const maxColors = 4;
  static const maxShapes = 24;

  /// At least one, all opaque.
  final List<Color> colors;
  final List<AppSceneShape> shapes;

  @override
  bool operator ==(Object other) =>
      other is AppSceneSpec && listEquals(other.colors, colors) && listEquals(other.shapes, shapes);

  @override
  int get hashCode => Object.hash(Object.hashAll(colors), Object.hashAll(shapes));
}

/// Places that can have lines of their own.
enum AppFramePlace { search, row, composer, panel, voice, window, bubble, avatar }

/// Lines of a place: a solid one along its edge and a dashed one [gap] outside.
/// A panel at the bottom has them only above itself.
@immutable
class AppFrameSpec {
  const AppFrameSpec({this.line, this.dash, this.width = 2, this.gap = 0});

  final Color? line;
  final Color? dash;
  final double width;
  final double gap;

  @override
  bool operator ==(Object other) =>
      other is AppFrameSpec && other.line == line && other.dash == dash && other.width == width && other.gap == gap;

  @override
  int get hashCode => Object.hash(line, dash, width, gap);
}

@immutable
class AppDecor {
  const AppDecor({this.scene, this.frames = const {}, this.titleFont});

  /// `null`: the usual grounds, nothing is seen through.
  final AppSceneSpec? scene;
  final Map<AppFramePlace, AppFrameSpec> frames;

  /// A font from [appTitleFonts] or `appFonts`; `null` for the one of all texts.
  final String? titleFont;

  AppDecor withoutScene() => AppDecor(frames: frames, titleFont: titleFont);

  static Color? _color(Object? v) => switch (parseThemeColor(v)) {
    final argb? => Color(argb),
    null => null,
  };

  static double _number(Object? v, double or, double min, double max) =>
      v is num && v.isFinite ? v.toDouble().clamp(min, max) : or;

  static AppSceneSpec? _scene(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    final colors = [
      if (j['colors'] case final List<Object?> all)
        for (final c in all.take(AppSceneSpec.maxColors)) ?_color(c)?.withValues(alpha: 1),
    ];
    if (colors.isEmpty) return null;
    final shapes = <AppSceneShape>[];
    if (j['shapes'] case final List<Object?> all) {
      for (final s in all.take(AppSceneSpec.maxShapes)) {
        if (s is! Map<String, dynamic>) continue;
        final kind = AppSceneKind.values.asNameMap()[s['kind']];
        final color = _color(s['color']);
        if (kind == null || color == null) continue;
        shapes.add(
          AppSceneShape(
            kind: kind,
            color: color,
            x: _number(s['x'], 0.5, -1, 2),
            y: _number(s['y'], 0.5, -1, 2),
            size: _number(s['size'], 100, 2, 4000),
            width: _number(s['width'], kind == AppSceneKind.star ? 0 : 2, 0, 20),
            shift: _number(s['shift'], 0, 0, 1),
          ),
        );
      }
    }
    return AppSceneSpec(colors: colors, shapes: shapes);
  }

  /// From the JSON of a look; unknown and damaged fields are skipped. [fonts]
  /// are those the app has.
  static AppDecor parse(Map<String, dynamic> json, List<String> fonts) {
    final frames = <AppFramePlace, AppFrameSpec>{};
    if (json['frames'] case final Map<String, dynamic> all) {
      for (final place in AppFramePlace.values) {
        final f = all[place.name];
        if (f is! Map<String, dynamic>) continue;
        final spec = AppFrameSpec(
          line: _color(f['line']),
          dash: _color(f['dash']),
          width: _number(f['width'], 2, 1, 4),
          gap: _number(f['gap'], 0, 0, 6),
        );
        if (spec.line != null || spec.dash != null) frames[place] = spec;
      }
    }
    final font = json['title_font'];
    return AppDecor(
      scene: _scene(json['scene']),
      frames: frames,
      titleFont: fonts.contains(font) || appTitleFonts.contains(font) ? font as String : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppDecor && other.scene == scene && mapEquals(other.frames, frames) && other.titleFont == titleFont;

  @override
  int get hashCode => Object.hash(scene, titleFont, Object.hashAllUnordered(frames.values));
}
