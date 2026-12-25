// Geometry of what is on the screen now: circles are circles, a button with one icon is a square,
// the icon is exactly in the middle of it and on whole pixels.

import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';

/// A larger holder of an icon is not a button but a panel.
const _largest = 80.0;

/// A round picture with a name is wider than high on purpose: only plain circles are checked.
bool _circle(RenderObject o) => switch (o) {
  RenderDecoratedBox(:final BoxDecoration decoration) => decoration.shape == BoxShape.circle,
  RenderPhysicalShape(:final ShapeBorderClipper clipper) => clipper.shape is CircleBorder,
  RenderClipOval() => true,
  _ => false,
};

bool _visible(Decoration d) =>
    d is! BoxDecoration || (d.color?.a ?? 0) > 0 || d.border != null || d.image != null || d.gradient != null;

/// What was found, a line per problem.
Set<String> auditIcons(WidgetTester tester) {
  final problems = <String>{};
  Rect rect(RenderBox b) => MatrixUtils.transformRect(b.getTransformTo(null), Offset.zero & b.size);
  bool whole(double v) => (v - v.roundToDouble()).abs() < 0.02;
  String place(Element e) {
    final names = <String>[];
    e.visitAncestorElements((a) {
      final name = '${a.widget.runtimeType}';
      if (name.startsWith('App') || name.startsWith('_App')) names.add(name);
      return names.length < 3;
    });
    return names.reversed.join(' > ');
  }

  bool texts(RenderBox b) {
    var count = 0;
    void visit(RenderObject o) {
      if (o is RenderParagraph && o.size.longestSide > 0 && o.text.toPlainText().trim().isNotEmpty) count++;
      if (count < 2) o.visitChildren(visit);
    }

    visit(b);
    return count > 1;
  }

  for (final e in find.byWidgetPredicate((_) => true).evaluate()) {
    if (e is! RenderObjectElement) continue;
    final o = e.renderObject;
    if (o is RenderBox && o.hasSize && _circle(o) && (o.size.width - o.size.height).abs() > 0.01) {
      problems.add('not a circle ${o.size.width}x${o.size.height}: ${place(e)}');
    }
    if (o is RenderBox && o.hasSize && _circle(o)) {
      final r = rect(o);
      if (!whole(r.width) || !whole(r.left) || !whole(r.top)) {
        problems.add(
          'a circle between pixels ${r.width.toStringAsFixed(1)} at ${(r.left % 1).toStringAsFixed(2)},${(r.top % 1).toStringAsFixed(2)}: ${place(e)}',
        );
      }
    }
  }
  for (final e in find.byType(Icon).evaluate()) {
    final icon = e.widget as Icon;
    final glyph = find.descendant(of: find.byWidget(icon), matching: find.byType(RichText));
    if (glyph.evaluate().isEmpty) continue;
    final inner = glyph.evaluate().first.renderObject! as RenderBox;
    if (!inner.hasSize || inner.size.isEmpty) continue;
    final at = rect(inner);
    // Every holder: the background, its border, the light under the mouse.
    e.visitAncestorElements((a) {
      final o = a.renderObject;
      if (o is! RenderBox || !o.hasSize) return true;
      // It stands where the layout put it and moves what is inside.
      if (o is RenderCrisp) return true;
      if (o.size.width > _largest || o.size.height > _largest || texts(o)) return false;
      final holder =
          a is RenderObjectElement &&
          (_circle(o) || o is RenderPhysicalShape || o is RenderDecoratedBox && _visible(o.decoration));
      if (!holder) return true;
      final box = rect(o);
      final off = at.center - box.center;
      final what = '${icon.icon?.codePoint.toRadixString(16)} ${place(e)}';
      if ((box.width - box.height).abs() > 0.01) {
        problems.add('not a square ${box.width.toStringAsFixed(1)}x${box.height.toStringAsFixed(1)}: $what');
      }
      if (off.distance > 0.02) {
        problems.add('off the middle by ${off.dx.toStringAsFixed(2)},${off.dy.toStringAsFixed(2)}: $what');
      }
      if (!whole(box.left) || !whole(box.top)) {
        problems.add(
          'a button between pixels, ${box.width.toStringAsFixed(1)} at ${(box.left % 1).toStringAsFixed(2)},${(box.top % 1).toStringAsFixed(2)}: $what',
        );
      }
      final gap = at.top - box.top;
      if ((gap - gap.roundToDouble()).abs() > 0.02) {
        problems.add('between pixels, ${at.width.toStringAsFixed(1)} in ${box.width.toStringAsFixed(1)}: $what');
      }
      return true;
    });
  }
  return problems;
}

/// Where something says that it can be pressed (the cursor, a hint of a button), it can be: checked
/// in the corners, at the edges and in the middle of every button.
Set<String> auditPresses(WidgetTester tester) {
  final problems = <String>{};
  // Everything that takes a press, by the object that is hit.
  final taps = <RenderObject>{};
  for (final e in find.byType(RawGestureDetector).evaluate()) {
    final gestures = (e.widget as RawGestureDetector).gestures;
    if (!gestures.keys.any((g) => g == TapGestureRecognizer || '$g'.contains('Drag') || '$g'.contains('Pan'))) continue;
    void listener(Element x) {
      if (x.renderObject case final RenderPointerListener o) {
        taps.add(o);
      } else {
        x.visitChildren(listener);
      }
    }

    e.visitChildren(listener);
  }
  final view = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  for (final e in find.byType(MouseRegion).evaluate()) {
    final region = e.widget as MouseRegion;
    if (region.cursor != SystemMouseCursors.click) continue;
    final box = e.renderObject! as RenderBox;
    if (!box.hasSize || box.size.isEmpty) continue;
    final r = MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
    for (final dx in [r.left + 0.6, r.left + 2.5, r.center.dx, r.right - 2.5, r.right - 0.6]) {
      for (final dy in [r.top + 0.6, r.top + 2.5, r.center.dy, r.bottom - 2.5, r.bottom - 0.6]) {
        final at = Offset(dx, dy);
        if (!view.contains(at)) continue;
        final path = tester.hitTestOnBinding(at).path.map((x) => x.target).toList();
        // The cursor is decided by the topmost region that has one.
        final top = path.whereType<RenderMouseRegion>().where((m) => m.cursor != MouseCursor.defer).firstOrNull;
        // The stock slider takes the presses itself.
        if (top != box || path.any(taps.contains) || path.any((x) => '${x.runtimeType}' == '_RenderSlider')) continue;
        final names = <String>[];
        e.visitAncestorElements((a) {
          if ('${a.widget.runtimeType}'.contains('App')) names.add('${a.widget.runtimeType}');
          return names.length < 3;
        });
        problems.add(
          'lights up but cannot be pressed at ${(at - r.topLeft)} of ${r.size}: ${names.reversed.join(' > ')}',
        );
      }
    }
  }
  return problems;
}

/// What has its own background (a button, a card, a field) or is lit under the mouse never sticks to a
/// neighbour or to the edge of the panel it lies on.
Set<String> auditGaps(WidgetTester tester) {
  final filled = <(Rect, Element)>[];
  final lit = <(Rect, Element)>[];
  final view = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  // Not covered by a window or a menu.
  bool seen(Rect r, Element e) =>
      tester.hitTestOnBinding(r.intersect(view).center).path.any((x) => x.target == e.renderObject);

  Rect? rectOf(Element e) {
    final box = e.renderObject;
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return null;
    final r = MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
    return r.overlaps(view) && r.shortestSide > 14 ? r : null;
  }

  const inner = {
    'AppLitRow',
    'AppRowHang',
    'AppRows',
    'AppTooltip',
    'AppLongPress',
    'AppPressArea',
    'AppCrisp',
    'AppThemeSpot',
    'AppHover',
    'AppInk',
  };
  bool rounded(BorderRadiusGeometry? r) => r != null && r != BorderRadius.zero;
  for (final e in find.byWidgetPredicate((_) => true).evaluate()) {
    final w = e.widget;
    final shown = switch (w) {
      DecoratedBox(:final BoxDecoration decoration) =>
        (decoration.color?.a ?? 0) > 0.05 && (rounded(decoration.borderRadius) || decoration.shape == BoxShape.circle),
      Material(:final color, :final borderRadius, :final shape) =>
        (color?.a ?? 0) > 0.05 && (rounded(borderRadius) || shape != null),
      _ => false,
    };
    // Rows of a phone light up from edge to edge, videos and pictures do not light up at all.
    final light = switch (w) {
      AppHover() => w.onTap != null && w.light && (w.circle || rounded(w.borderRadius)),
      AppInk() => w.onTap != null && w.light && (w.circle || rounded(w.borderRadius)),
      AppPressArea() => w.pressable && _litRow(e),
      _ => false,
    };
    if (!shown && !light) continue;
    var r = rectOf(e);
    if (r == null || !seen(r, e)) continue;
    // The light goes beyond the button.
    if (w is AppHover) r = w.padding.inflateRect(r);
    (shown ? filled : lit).add((r, e));
  }
  String name(Element e) {
    final names = <String>[];
    e.visitAncestorElements((a) {
      final n = '${a.widget.runtimeType}';
      if (n.contains('App') && !inner.contains(n)) names.add(n);
      return names.length < 2;
    });
    var text = '';
    void words(RenderObject x) {
      if (text.isEmpty && x is RenderParagraph) text = x.text.toPlainText();
      if (text.isEmpty) x.visitChildren(words);
    }

    words(e.renderObject!);
    return '${names.reversed.join('>')} "${text.substring(0, min(16, text.length))}"';
  }

  final problems = <String>{};
  for (final (r, e) in lit) {
    e.visitAncestorElements((a) {
      final box = a.renderObject;
      if (a is! RenderObjectElement || box is! RenderBox || !box.hasSize) return true;
      final panel = switch (a.widget) {
        DecoratedBox(:final decoration) => _visible(decoration),
        ColoredBox(:final color) => color.a > 0,
        PhysicalShape() || PhysicalModel() || ClipRect() || ClipRRect() || Viewport() => true,
        _ => false,
      };
      if (!panel) return true;
      final cuts = a.widget is ClipRect || a.widget is Viewport;
      final p = MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
      // Its own background.
      if ((p.width - r.width).abs() < 1 && (p.height - r.height).abs() < 1) return true;
      final edges = {
        'left': r.left - p.left,
        'top': r.top - p.top,
        'right': p.right - r.right,
        'bottom': p.bottom - r.bottom,
      };
      for (final MapEntry(key: side, value: gap) in edges.entries) {
        // What only cuts has no visible edge of its own; a list is also scrolled under its edges.
        if (gap >= (cuts ? -0.5 : 4) || a.widget is Viewport && (side == 'top' || side == 'bottom')) continue;
        problems.add('touches the edge, ${gap.toStringAsFixed(1)} $side: ${name(e)} in ${a.widget.runtimeType}');
      }
      return false;
    });
  }
  // Messages of one author stand closer.
  bool bubbles(Element a, Element b) => [a, b].every((e) => e.findAncestorWidgetOfExactType<AppBubble>() != null);
  final all = [...filled, ...lit];
  for (var i = 0; i < all.length; i++) {
    final (a, ea) = all[i];
    for (final (b, eb) in all.skip(i + 1)) {
      final across = min(a.bottom, b.bottom) - max(a.top, b.top);
      final along = min(a.right, b.right) - max(a.left, b.left);
      final side = across > min(a.height, b.height) * 0.5 ? max(a.left, b.left) - min(a.right, b.right) : 99.0;
      final below = along > min(a.width, b.width) * 0.5 ? max(a.top, b.top) - min(a.bottom, b.bottom) : 99.0;
      final gap = min(side, below);
      if (gap < -0.5 || gap >= 4 || gap >= 2 && bubbles(ea, eb)) continue;
      problems.add(
        'stick together, ${gap.toStringAsFixed(1)} ${side < below ? 'beside' : 'below'}: ${name(ea)} | ${name(eb)}',
      );
    }
  }
  return problems;
}

bool _litRow(Element e) {
  var row = false;
  e.visitAncestorElements((a) {
    if (a.widget case final AppLitRow w) row = !w.flat;
    return a.widget is! AppLitRow && a.widget is! AppHover && a.widget is! AppInk;
  });
  return row;
}

/// A line of text alone in a button or a field, or beside an icon, lies in the middle of it.
Set<String> auditTexts(WidgetTester tester) {
  final problems = <String>{};
  for (final e in find.byType(RichText).evaluate()) {
    final o = e.renderObject! as RenderParagraph;
    final text = o.text.toPlainText();
    if (!o.hasSize || o.size.isEmpty || !RegExp('[A-Za-zА-Яа-я0-9]').hasMatch(text)) continue;
    final style = o.text.style ?? (o.text as TextSpan).children?.first.style;
    final size = o.textScaler.scale(style?.fontSize ?? 14);
    if (o.size.height > size * 2) continue;
    final base = o.getDryBaseline(o.constraints, TextBaseline.alphabetic)!;
    final at = o.localToGlobal(Offset(0, base - size * 0.34)).dy;
    e.visitAncestorElements((a) {
      final box = a.renderObject;
      if (box is! RenderBox || !box.hasSize) return true;
      var lines = 0;
      void count(RenderObject x) {
        if (x is RenderParagraph && RegExp('[A-Za-zА-Яа-я0-9]').hasMatch(x.text.toPlainText())) lines++;
        x.visitChildren(count);
      }

      count(box);
      if (lines > 1 || box.size.height > 64) return false;
      final holder =
          a.widget is AppHover ||
          a.widget is AppInk ||
          box is RenderDecoratedBox && _visible(box.decoration) ||
          box is RenderPhysicalShape && box.color.a > 0;
      if (!holder) return true;
      final middle = box.localToGlobal(box.size.center(Offset.zero)).dy;
      if ((at - middle).abs() > 0.8) {
        problems.add('text off the middle by ${(at - middle).toStringAsFixed(1)}: "$text" in ${a.widget.runtimeType}');
      }
      return false;
    });
  }
  return problems;
}

/// Sliders: beside them, texts, icons and buttons keep at least 8 away along the line and never lie
/// on the thumb.
Set<String> auditSliders(WidgetTester tester) {
  final problems = <String>{};
  Rect rect(RenderBox b) => MatrixUtils.transformRect(b.getTransformTo(null), Offset.zero & b.size);
  for (final e in find.byType(AppSlider).hitTestable().evaluate()) {
    final slider = e.renderObject! as RenderBox;
    final r = rect(slider);
    final row = e.findAncestorWidgetOfExactType<Row>();
    if (row == null) continue;
    Element? holder;
    e.visitAncestorElements((a) {
      holder = a;
      return a.widget != row;
    });
    void visit(Element n) {
      if (n == e) return;
      final o = n.renderObject;
      final solid =
          n.widget is AppIconButton || n.widget is AppIcon || (o is RenderParagraph && n is RenderObjectElement);
      if (solid && o is RenderBox && o.hasSize && !o.size.isEmpty) {
        final other = rect(o);
        final level = other.top < r.bottom && other.bottom > r.top;
        final gap = max(other.left - r.right, r.left - other.right);
        if (level && gap < 7.9) problems.add('${gap.toStringAsFixed(1)} between a slider and ${n.widget.runtimeType}');
        return;
      }
      n.visitChildren(visit);
    }

    holder!.visitChildren(visit);
  }
  return problems;
}
