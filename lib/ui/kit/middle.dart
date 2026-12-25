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

/// The height of a line and how much lower than its middle the letters lie.
(double, double) middleOf(BuildContext context, TextStyle? style, {double letters = LetterMiddle.text}) {
  final full = DefaultTextStyle.of(context).style.merge(style);
  final scaler = MediaQuery.textScalerOf(context);
  final size = scaler.scale(full.fontSize ?? 14);
  final (line, baseline) = _measured.of(full, size);
  return (line, (baseline - size * letters - line / 2).clamp(-3.0, 3.0));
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
class AppLifted extends StatelessWidget {
  const AppLifted({super.key, required this.style, this.letters = LetterMiddle.text, required this.child});

  final TextStyle? style;
  final double letters;
  final Widget child;

  @override
  Widget build(BuildContext context) => _Lift(
    by: middleOf(context, style, letters: letters).$2,
    ratio: MediaQuery.devicePixelRatioOf(context),
    child: child,
  );
}

/// Moves only the picture, by whole pixels of the screen: letters stay sharp, sizes stay the same.
class _Lift extends SingleChildRenderObjectWidget {
  const _Lift({required this.by, required this.ratio, super.child});

  final double by;
  final double ratio;

  double get _shift => -(by * ratio).round() / ratio;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLift(_shift);

  @override
  void updateRenderObject(BuildContext context, _RenderLift renderObject) => renderObject.shift = _shift;
}

class _RenderLift extends RenderProxyBox {
  _RenderLift(this._shift);

  double _shift;
  set shift(double value) {
    if (value == _shift) return;
    _shift = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void paint(PaintingContext context, Offset offset) => super.paint(context, offset.translate(0, _shift));

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) => transform.translateByDouble(0, _shift, 0, 1);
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
