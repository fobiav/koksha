import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Stands on whole pixels of the screen: a small circle or an icon that falls between them looks
/// crooked.
class AppCrisp extends SingleChildRenderObjectWidget {
  const AppCrisp({super.key, super.child});

  @override
  RenderCrisp createRenderObject(BuildContext context) => RenderCrisp(MediaQuery.devicePixelRatioOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderCrisp renderObject) =>
      renderObject.pixels = MediaQuery.devicePixelRatioOf(context);
}

/// The area of a button, exactly of its shape: the light, the cursor, the hint and the press all
/// lie inside, so what lights up can always be pressed. Every button of the app is in one.
class AppPressArea extends AppCrisp {
  const AppPressArea({super.key, this.borderRadius, this.circle = false, super.child});

  final BorderRadius? borderRadius;
  final bool circle;

  @override
  RenderPressArea createRenderObject(BuildContext context) =>
      RenderPressArea(MediaQuery.devicePixelRatioOf(context), borderRadius: borderRadius, circle: circle);

  @override
  void updateRenderObject(BuildContext context, RenderPressArea renderObject) {
    super.updateRenderObject(context, renderObject);
    renderObject
      ..borderRadius = borderRadius
      ..circle = circle;
  }
}

class RenderCrisp extends RenderProxyBox {
  RenderCrisp(this._pixels);

  double _pixels;
  set pixels(double value) {
    if (_pixels == value) return;
    _pixels = value;
    markNeedsPaint();
  }

  /// How far the child is moved to the nearest pixel.
  Offset _shift = Offset.zero;

  Offset _toPixel() {
    // Turned or scaled (an animation): there are no whole pixels to stand on.
    final at = MatrixUtils.getAsTranslation(getTransformTo(null));
    if (at == null) return Offset.zero;
    double shift(double v) => (v * _pixels).roundToDouble() / _pixels - v;
    return Offset(shift(at.dx), shift(at.dy));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _shift = _toPixel();
    super.paint(context, offset + _shift);
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    transform.translateByDouble(_shift.dx, _shift.dy, 0, 1);
  }
}

class RenderPressArea extends RenderCrisp {
  RenderPressArea(super.pixels, {this.borderRadius, this.circle = false});

  BorderRadius? borderRadius;
  bool circle;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final area = Offset.zero & size;
    final inside = circle
        ? (position - area.center).distance <= size.shortestSide / 2
        : borderRadius == null || borderRadius!.toRRect(area).contains(position);
    return inside && super.hitTest(result, position: position);
  }
}
