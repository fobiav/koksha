import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_hover.dart';
import 'middle.dart';

/// Kind of button. There are no others: a special button means a new option
/// here.
enum AppButtonVariant {
  /// The main action of the screen (one per screen).
  primary,

  /// An ordinary action.
  secondary,

  /// Join, accept: green.
  success,

  /// A dangerous action (delete, leave).
  danger,

  /// Without background: secondary actions in rows and panels.
  ghost,
}

/// A button with text and an optional icon.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.secondary,
    this.icon,
    this.busy = false,
    this.expand = false,
  });

  final String label;

  /// `null`: the button is inactive.
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;

  /// An action is running: an indicator is shown, presses are ignored.
  final bool busy;

  /// Stretch to the full width.
  final bool expand;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _hover = false;
  bool _pressed = false;

  /// Reached with the keyboard.
  bool _focused = false;

  /// The label did not fit: the whole of it is in a hint.
  final _label = GlobalKey();
  bool _cut = false;

  void _onHover(bool on) {
    final text = _label.currentContext?.findRenderObject();
    setState(() {
      _hover = on;
      _cut = text is RenderParagraph && text.didExceedMaxLines;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final enabled = widget.onPressed != null && !widget.busy;

    final (Color bg, Color fg) = switch (widget.variant) {
      AppButtonVariant.primary => (c.accent, c.onAccent),
      AppButtonVariant.secondary => (c.surfaceRaised, c.text),
      AppButtonVariant.success => (c.success, c.onAccent),
      AppButtonVariant.danger => (c.danger, c.onAccent),
      AppButtonVariant.ghost => (c.surfaceRaised.withValues(alpha: 0), c.text),
    };
    // Under the mouse and pressed only the colour changes.
    final light = !enabled
        ? 0.0
        : _pressed
        ? 0.2
        : _hover
        ? 0.1
        : 0.0;
    final radius = BorderRadius.circular(t.radii.m);

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.busy)
          SizedBox.square(
            dimension: t.sizes.iconS,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (widget.icon != null)
          Icon(widget.icon, size: t.sizes.iconS, color: fg),
        if (widget.busy || widget.icon != null) SizedBox(width: t.space.s),
        Flexible(
          child: AppLine(
            widget.label,
            key: _label,
            style: t.text.label.copyWith(color: fg),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      enabled: enabled,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (on) => setState(() => _focused = on),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed?.call())},
        child: AppHover(
          onTap: enabled ? widget.onPressed : null,
          tooltip: _cut ? widget.label : null,
          light: false,
          onHover: _onHover,
          borderRadius: radius,
          child: Listener(
            onPointerDown: (_) => setState(() => _pressed = true),
            onPointerUp: (_) => setState(() => _pressed = false),
            onPointerCancel: (_) => setState(() => _pressed = false),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 120),
              opacity: enabled || widget.busy ? 1 : 0.5,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                constraints: BoxConstraints(minHeight: t.sizes.row),
                padding: EdgeInsets.symmetric(horizontal: t.space.l, vertical: t.space.xs),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(c.textStrong.withValues(alpha: light), bg),
                  borderRadius: radius,
                ),
                foregroundDecoration: _focused
                    ? BoxDecoration(
                        borderRadius: radius,
                        border: Border.all(color: c.textStrong, width: 2),
                      )
                    : null,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Buttons side by side, all as wide as the widest one; the main one is the last. Where they do not
/// fit in a row, they stand one under another over the whole width, the main one first.
class AppButtons extends MultiChildRenderObjectWidget {
  const AppButtons({super.key, required super.children, this.end = false, this.fill = false});

  /// At the right edge (in a window), not at the left one.
  final bool end;

  /// Several of them take the whole width.
  final bool fill;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderButtons(end: end, fill: fill, gap: context.tokens.space.s);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) => (renderObject as _RenderButtons)
    ..end = end
    ..fill = fill
    ..gap = context.tokens.space.s;
}

class _ButtonData extends ContainerBoxParentData<RenderBox> {}

class _RenderButtons extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _ButtonData>, RenderBoxContainerDefaultsMixin<RenderBox, _ButtonData> {
  _RenderButtons({required this._end, required this._fill, required this._gap});

  bool _end;
  set end(bool value) {
    if (_end == value) return;
    _end = value;
    markNeedsLayout();
  }

  bool _fill;
  set fill(bool value) {
    if (_fill == value) return;
    _fill = value;
    markNeedsLayout();
  }

  double _gap;
  set gap(double value) {
    if (_gap == value) return;
    _gap = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ButtonData) child.parentData = _ButtonData();
  }

  double get _widest => getChildrenAsList().fold(0, (w, b) => max(w, b.getMaxIntrinsicWidth(double.infinity)));
  double get _inRow => childCount == 0 ? 0 : _widest * childCount + _gap * (childCount - 1);

  @override
  double computeMinIntrinsicWidth(double height) => _widest;

  @override
  double computeMaxIntrinsicWidth(double height) => _inRow;

  @override
  double computeMinIntrinsicHeight(double width) => getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) => computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) => _place(constraints, (b, c) => b.getDryLayout(c), null);

  Size _place(BoxConstraints box, Size Function(RenderBox, BoxConstraints) lay, void Function(RenderBox, Offset)? put) {
    final all = getChildrenAsList();
    if (all.isEmpty) return box.smallest;
    var width = _widest.ceilToDouble();
    final gaps = _gap * (all.length - 1);
    if (_fill && all.length > 1 && box.hasBoundedWidth) width = max(width, (box.maxWidth - gaps) / all.length);
    final row = width * all.length + gaps;
    if (row <= box.maxWidth) {
      final total = _end && box.hasBoundedWidth ? box.maxWidth : box.constrainWidth(row);
      var height = 0.0;
      var x = _end ? total - row : 0.0;
      for (final b in all) {
        height = max(height, lay(b, BoxConstraints.tightFor(width: width)).height);
        put?.call(b, Offset(x, 0));
        x += width + _gap;
      }
      return box.constrain(Size(total, height));
    }
    final columns = _end ? 1 : (box.maxWidth + _gap) ~/ (width + _gap);
    if (columns > 1) {
      var y = 0.0;
      for (var i = 0; i < all.length; i += columns) {
        var height = 0.0;
        for (var k = i; k < min(i + columns, all.length); k++) {
          height = max(height, lay(all[k], BoxConstraints.tightFor(width: width)).height);
          put?.call(all[k], Offset((k - i) * (width + _gap), y));
        }
        y += height + _gap;
      }
      return box.constrain(Size(columns * (width + _gap) - _gap, y - _gap));
    }
    var y = 0.0;
    for (final b in _end ? all.reversed : all) {
      put?.call(b, Offset(0, y));
      y += lay(b, BoxConstraints.tightFor(width: box.maxWidth)).height + _gap;
    }
    return box.constrain(Size(box.maxWidth, y - _gap));
  }

  @override
  void performLayout() => size = _place(constraints, (b, c) {
    b.layout(c, parentUsesSize: true);
    return b.size;
  }, (b, at) => (b.parentData! as _ButtonData).offset = at);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
