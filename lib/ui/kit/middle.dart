// Text in the middle of a button, a row, a circle or a field: fonts put it above or below the middle
// of its line, every font by its own, and beside an icon it looks crooked.

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Half the height of letters as a share of the font size.
abstract final class LetterMiddle {
  /// Between small letters and capitals.
  static const text = 0.33;

  /// Capitals and digits.
  static const capitals = 0.355;
}

/// The height of a line and the room above and below its letters.
typedef LineMetricsOf = ({double line, double above, double below});

LineMetricsOf middleOf(BuildContext context, TextStyle? style, {double letters = LetterMiddle.text}) {
  final full = DefaultTextStyle.of(context).style.merge(style);
  final scaler = MediaQuery.textScalerOf(context);
  final size = scaler.scale(full.fontSize ?? 14);
  final (line, baseline) = _measured.of(full, size);
  final middle = baseline - size * letters;
  return (line: line, above: middle, below: line - middle);
}

/// One line of interface text whose letters lie in the middle of it. Everything but messages is
/// written with it (and with [AppText] above it).
class AppLine extends StatelessWidget {
  const AppLine(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.letters = LetterMiddle.text,
  });

  /// Emoji fill their line by themselves.
  const AppLine.emoji(this.text, {super.key, this.style})
    : maxLines = null,
      overflow = null,
      textAlign = null,
      letters = null;

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final double? letters;

  @override
  Widget build(BuildContext context) {
    final line = Text(text, style: style, maxLines: maxLines, overflow: overflow, textAlign: textAlign);
    return letters == null ? line : AppLifted(style: style, letters: letters!, child: line);
  }
}

/// A letter or a number exactly in the middle of a circle.
class AppCentredText extends StatelessWidget {
  const AppCentredText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      AppLine(text, style: style, textAlign: TextAlign.center, maxLines: 1, letters: LetterMiddle.capitals);
}

/// The same for a text of several styles; [style] is the main one.
class AppLifted extends SingleChildRenderObjectWidget {
  const AppLifted({super.key, required this.style, this.letters = LetterMiddle.text, required Widget super.child});

  final TextStyle? style;
  final double letters;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEvenLine(middleOf(context, style, letters: letters), MediaQuery.devicePixelRatioOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) => (renderObject as _RenderEvenLine)
    ..metrics = middleOf(context, style, letters: letters)
    ..pixels = MediaQuery.devicePixelRatioOf(context);
}

/// Lays a line out by its letters and not by the box of the font: the room above the letters is equal
/// to the room below them. The height stays that of the line, so everything around it (a button, a row)
/// only has to centre it.
class _RenderEvenLine extends RenderShiftedBox {
  _RenderEvenLine(this._metrics, this._pixels) : super(null);

  LineMetricsOf _metrics;
  set metrics(LineMetricsOf value) {
    if (value == _metrics) return;
    _metrics = value;
    markNeedsLayout();
  }

  double _pixels;
  set pixels(double value) {
    if (value == _pixels) return;
    _pixels = value;
    markNeedsLayout();
  }

  /// Whole pixels of the screen: letters stay sharp.
  double get _top {
    final (line: _, :above, :below) = _metrics;
    return ((below - above) / 2 * _pixels).round() / _pixels;
  }

  @override
  double computeMinIntrinsicWidth(double height) => child?.getMinIntrinsicWidth(height) ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) => child?.getMaxIntrinsicWidth(height) ?? 0;

  @override
  double computeMinIntrinsicHeight(double width) => child?.getMinIntrinsicHeight(width) ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) => child?.getMaxIntrinsicHeight(width) ?? 0;

  @override
  Size computeDryLayout(BoxConstraints constraints) => child?.getDryLayout(constraints) ?? constraints.smallest;

  @override
  double? computeDryBaseline(BoxConstraints constraints, TextBaseline baseline) {
    final y = child?.getDryBaseline(constraints, baseline);
    return y == null ? null : y + _top;
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = child.size;
    (child.parentData! as BoxParentData).offset = Offset(0, _top);
  }
}

final _measured = _Measured();

/// Measuring a font costs a layout, and there are only a few dozen of styles.
class _Measured {
  final _known = <Object, (double, double)>{};
  bool _listens = false;

  (double, double) of(TextStyle style, double size) {
    if (!_listens) {
      _listens = true;
      // A font has been loaded: the same name now means other letters.
      PaintingBinding.instance.systemFonts.addListener(_known.clear);
    }
    final key = (style.fontFamily, style.fontWeight, style.fontStyle, style.height, style.leadingDistribution, size);
    final known = _known[key];
    if (known != null) return known;
    final painter = TextPainter(
      text: TextSpan(
        text: 'x',
        style: style.copyWith(fontSize: size),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final result = (painter.height, painter.computeDistanceToActualBaseline(TextBaseline.alphabetic));
    painter.dispose();
    if (_known.length > 200) _known.remove(_known.keys.first);
    return _known[key] = result;
  }
}
