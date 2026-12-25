import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_long_press.dart';
import 'app_menu.dart';
import 'middle.dart';

/// Full-screen picture viewer: paging with arrows, the ← → keys and swipes, a
/// counter; Esc and a click past the picture close it. `itemBuilder` decides what to show.
Future<void> showAppLightbox(
  BuildContext context, {
  required int count,
  required int initial,
  required Widget Function(BuildContext context, int index) itemBuilder,
  required String closeTooltip,
  required String Function(int index) counter,
  List<AppLightboxAction> Function(int index)? actions,
}) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      pageBuilder: (_, _, _) => AppLightbox(
        count: count,
        initial: initial,
        itemBuilder: itemBuilder,
        closeTooltip: closeTooltip,
        counter: counter,
        actions: actions,
      ),
      transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
    ),
  );
}

/// An action with the picture (copy, save…): a button in the viewer header and
/// an item of the menu on the right button or a long press.
class AppLightboxAction {
  const AppLightboxAction({required this.icon, required this.tooltip, required this.onPressed});
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
}

class AppLightbox extends StatefulWidget {
  const AppLightbox({
    super.key,
    required this.count,
    required this.initial,
    required this.itemBuilder,
    required this.closeTooltip,
    required this.counter,
    this.actions,
  });

  final int count;
  final int initial;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final String closeTooltip;
  final String Function(int index) counter;
  final List<AppLightboxAction> Function(int index)? actions;

  @override
  State<AppLightbox> createState() => _AppLightboxState();
}

class _AppLightboxState extends State<AppLightbox> {
  late final PageController _pages = PageController(initialPage: widget.initial);
  late int _index = widget.initial;
  final _focus = FocusNode();

  /// A zoomed picture is moved by the finger, the pages stay.
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= widget.count) return;
    _pages.animateToPage(next, duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
  }

  Future<void> _menu(Offset at) async {
    final actions = widget.actions?.call(_index) ?? const [];
    if (actions.isEmpty) return;
    final chosen = await showAppMenu(context, at, [for (final a in actions) AppMenuItem(a, a.tooltip, icon: a.icon)]);
    chosen?.onPressed();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        _go(-1);
      case LogicalKeyboardKey.arrowRight:
        _go(1);
      case LogicalKeyboardKey.escape:
        Navigator.of(context).maybePop();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = Colors.white;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Material(
        color: Colors.black.withValues(alpha: 0.92),
        child: IconTheme(
          data: IconThemeData(color: fg),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).maybePop(),
            child: Stack(
              children: [
                PageView.builder(
                  controller: _pages,
                  physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                  itemCount: widget.count,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => Padding(
                    // scale: the buttons are above the picture
                    padding: t.touch ? EdgeInsets.zero : EdgeInsets.fromLTRB(t.space.xl, 64, t.space.xl, t.space.xl),
                    child: _Zoom(
                      onZoom: (on) => setState(() => _zoomed = on),
                      onPulled: () => Navigator.of(context).maybePop(),
                      child: Center(
                        // A click on the picture itself does not close it.
                        child: AppLongPress(
                          onMenu: _menu,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {},
                            onSecondaryTapUp: (d) => _menu(d.globalPosition),
                            child: widget.itemBuilder(context, i),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: t.space.s,
                  left: t.space.m,
                  right: t.space.s,
                  child: Row(
                    children: [
                      AppLine(widget.counter(_index), style: t.text.body.copyWith(color: fg)),
                      const Spacer(),
                      for (final a in widget.actions?.call(_index) ?? const <AppLightboxAction>[]) ...[
                        AppIconButton(icon: a.icon, tooltip: a.tooltip, onPressed: a.onPressed),
                        SizedBox(width: t.space.xs),
                      ],
                      AppIconButton(
                        icon: AppIcons.close,
                        tooltip: widget.closeTooltip,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                ),
                if (_index > 0 && !t.touch)
                  Positioned(
                    left: t.space.s,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: AppIconButton(
                        icon: AppIcons.prev,
                        tooltip: MaterialLocalizations.of(context).previousPageTooltip,
                        plain: true,
                        onPressed: () => _go(-1),
                      ),
                    ),
                  ),
                if (_index < widget.count - 1 && !t.touch)
                  Positioned(
                    right: t.space.s,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: AppIconButton(
                        icon: AppIcons.next,
                        tooltip: MaterialLocalizations.of(context).nextPageTooltip,
                        plain: true,
                        onPressed: () => _go(1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Zoom with two fingers, the wheel or (on a phone) a double tap; a picture that
/// is not zoomed closes when pulled up or down by a finger.
class _Zoom extends StatefulWidget {
  const _Zoom({required this.onZoom, required this.onPulled, required this.child});

  final ValueChanged<bool> onZoom;
  final VoidCallback onPulled;
  final Widget child;

  @override
  State<_Zoom> createState() => _ZoomState();
}

class _ZoomState extends State<_Zoom> {
  late final _at = _Kept(_keep);
  final _picture = GlobalKey();
  Offset _tap = Offset.zero;
  bool _was = false;
  static const _double = 2.5;

  bool get _zoomed => _at.value.getMaxScaleOnAxis() > 1.01;

  @override
  void initState() {
    super.initState();
    _at.addListener(() {
      if (_was == _zoomed) return;
      _was = _zoomed;
      widget.onZoom(_was);
    });
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  /// A picture smaller than the screen stays in its middle; a larger one goes no
  /// further than its edges.
  Matrix4 _keep(Matrix4 to) {
    final box = _picture.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return to;
    final picture = _pictureIn(box);
    final scale = to.getMaxScaleOnAxis();
    double along(double from, double till, double room, double now) {
      if ((till - from) * scale <= room) return (room - (from + till) * scale) / 2;
      return now.clamp(room - till * scale, -from * scale);
    }

    final now = to.getTranslation();
    return to.clone()..setTranslationRaw(
      along(picture.left, picture.right, box.size.width, now.x),
      along(picture.top, picture.bottom, box.size.height, now.y),
      0,
    );
  }

  /// Where the picture itself lies: the box around it takes the whole screen.
  Rect _pictureIn(RenderBox box) {
    RenderImage? image;
    void find(RenderObject o) {
      if (o is RenderImage) image ??= o;
      if (image == null) o.visitChildren(find);
    }

    find(box);
    final found = image;
    final raw = found?.image;
    if (found == null || raw == null || !found.hasSize) return Offset.zero & box.size;
    final own = Size(raw.width.toDouble(), raw.height.toDouble());
    final shown = applyBoxFit(found.fit ?? BoxFit.scaleDown, own / found.scale, found.size).destination;
    return MatrixUtils.transformRect(
      found.getTransformTo(box),
      Alignment.center.inscribe(shown, Offset.zero & found.size),
    );
  }

  void _toggle() => _at.value = _zoomed
      ? Matrix4.identity()
      : (Matrix4.identity()
          ..translateByDouble(-_tap.dx * (_double - 1), -_tap.dy * (_double - 1), 0, 1)
          ..scaleByDouble(_double, _double, 1, 1));

  @override
  Widget build(BuildContext context) {
    final viewer = InteractiveViewer(
      transformationController: _at,
      // Enlarged, the picture may take the margins too.
      clipBehavior: Clip.none,
      maxScale: 5,
      onInteractionEnd: (d) {
        final v = d.velocity.pixelsPerSecond;
        if (context.tokens.touch && !_zoomed && v.dy.abs() > 500 && v.dy.abs() > v.dx.abs()) widget.onPulled();
      },
      child: KeyedSubtree(key: _picture, child: widget.child),
    );
    if (!context.tokens.touch) return viewer;
    return GestureDetector(onDoubleTapDown: (d) => _tap = d.localPosition, onDoubleTap: _toggle, child: viewer);
  }
}

/// Passes every new position through [keep].
class _Kept extends TransformationController {
  _Kept(this.keep);

  final Matrix4 Function(Matrix4 to) keep;

  @override
  set value(Matrix4 to) => super.value = keep(to);
}
