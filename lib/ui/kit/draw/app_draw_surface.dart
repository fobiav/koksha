import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../theme/tokens.dart';
import '../app_icon.dart';
import '../app_toast.dart';
import 'app_draw_toolbar.dart';
import 'draw_model.dart';
import 'draw_painter.dart';
import 'draw_pen.dart';

/// The canvas: draws [board]; with [actions] catches the mouse and lets the
/// person draw. The background is transparent (over a shared screen) or the
/// board's ([background]).
class AppDrawSurface extends StatefulWidget {
  const AppDrawSurface({
    super.key,
    required this.board,
    this.actions,
    this.brush = const DrawBrush(),
    this.background = false,
    this.placing,
    this.nameOf,
  });

  final DrawBoard board;
  final DrawActions? actions;
  final DrawBrush brush;
  final bool background;

  /// The picture whose place is being chosen now.
  final ui.Image? placing;

  /// The author's name, written at the tip of the line while they draw.
  final String Function(String author)? nameOf;

  @override
  State<AppDrawSurface> createState() => _AppDrawSurfaceState();
}

class _AppDrawSurfaceState extends State<AppDrawSurface> with SingleTickerProviderStateMixin {
  final _focus = FocusNode();
  final _cache = DrawCache();
  final _frame = ValueNotifier(0);
  late final Ticker _ticker = createTicker(_onTick);

  Size _size = Size.zero;

  late final _pen = DrawPen(
    actions: () => widget.actions,
    brush: () => widget.brush,
    onBend: () => showAppToast(context, L10n.of(context).drawCurveHint),
  );

  /// Frame of the future picture.
  DrawStroke? _frameOf;

  String? _selected;
  DrawStroke? _editing;
  final _text = TextEditingController();
  final _textFocus = FocusNode();

  ({DrawStroke from, Offset at, bool resize})? _drag;

  DrawTool get _tool => widget.brush.tool;

  @override
  void initState() {
    super.initState();
    widget.board.addListener(_onBoard);
    _textFocus.addListener(() {
      if (!_textFocus.hasFocus) _commitText();
    });
    _onBoard();
  }

  @override
  void didUpdateWidget(AppDrawSurface old) {
    super.didUpdateWidget(old);
    if (old.board != widget.board) {
      old.board.removeListener(_onBoard);
      widget.board.addListener(_onBoard);
      _selected = null;
    }
    if (old.brush.tool != _tool) {
      _pen.finish();
      if (_tool != DrawTool.move && _tool != DrawTool.text) _selected = null;
    }
    if (widget.actions == null && old.actions != null) {
      _selected = null;
      _frameOf = null;
      _editing = null;
      _pen.drop();
    }
  }

  @override
  void dispose() {
    widget.board.removeListener(_onBoard);
    _ticker.dispose();
    _cache.dispose();
    _frame.dispose();
    _focus.dispose();
    _text.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  // ---------- Frames ----------

  /// Whether something moves without new events: the pointer trail, the
  /// author's name.
  bool get _busy => widget.board.fading || widget.board.strokes.any(_labelled);

  bool _labelled(DrawStroke s) =>
      widget.nameOf != null &&
      s.author != widget.actions?.me &&
      !s.isObject &&
      s.tool != DrawTool.eraser &&
      s.tool != DrawTool.laser &&
      DrawBoard.now() - (widget.board.touched[s.id] ?? 0) < 1500;

  void _onBoard() {
    _frame.value++;
    if (_busy && !_ticker.isActive) _ticker.start();
    // The selected item was erased or locked by others.
    if (_selected != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _onTick(Duration _) {
    widget.board.dropFaded();
    _frame.value++;
    if (!_busy) _ticker.stop();
  }

  // ---------- Mouse ----------

  Offset _norm(Offset p, {bool clamp = true}) {
    final o = Offset(p.dx / _size.width, p.dy / _size.height);
    return clamp ? Offset(o.dx.clamp(0, 1), o.dy.clamp(0, 1)) : o;
  }

  DrawStroke? _objectAt(Offset p) => widget.board.strokes.reversed
      .where((s) => s.isObject && s.done && drawObjectRect(s, _size).contains(p))
      .firstOrNull;

  void _down(PointerDownEvent e) {
    final p = _norm(e.localPosition);
    if (e.buttons == kSecondaryButton) return _pen.finish();
    if (e.buttons != kPrimaryButton) return;
    if (_editing != null) return _commitText();
    _focus.requestFocus();
    if (widget.placing != null) return setState(() => _frameOf = _pen.start(DrawTool.image, [p, p]));
    if (_pen.inPath) return _pen.down(p);
    switch (_tool) {
      case DrawTool.move:
        final hit = _objectAt(e.localPosition);
        setState(() => _selected = hit?.id);
        // A locked item can only be selected, so that it can be unlocked.
        if (hit != null && !hit.locked) _drag = (from: hit, at: p, resize: false);
      case DrawTool.text:
        final hit = _objectAt(e.localPosition);
        if (hit != null && hit.tool == DrawTool.text) {
          setState(() => _selected = hit.id);
          if (!hit.locked) _edit(hit);
        } else {
          setState(() => _selected = null);
          _edit(_pen.start(DrawTool.text, [p]).copyWith(style: widget.brush.text));
        }
      default:
        _pen.down(p);
    }
  }

  void _move(PointerEvent e) {
    if (_drag != null) return _dragTo(_norm(e.localPosition, clamp: false));
    final p = _norm(e.localPosition);
    if (_frameOf case final f?) return setState(() => _frameOf = f.copyWith(points: [f.points.first, p]));
    _pen.move(p);
  }

  void _up(PointerUpEvent e) {
    if (_drag != null) return _dragEnd();
    if (_frameOf case final f?) {
      setState(() => _frameOf = null);
      if (widget.placing != null) widget.actions!.placeImage(_imageCorners(f.points.first, f.points.last));
      return;
    }
    _pen.up();
  }

  /// A click without a frame: the picture takes a third of the canvas centred
  /// under the mouse; the frame is adjusted to its proportions.
  List<Offset> _imageCorners(Offset a, Offset b) {
    final image = widget.placing!;
    final aspect = image.width / image.height;
    // Height as a fraction for a width as a fraction.
    double heightOf(double w) => w * _size.width / aspect / _size.height;
    final frame = Rect.fromPoints(a, b);
    if (frame.width * _size.width < 12 && frame.height * _size.height < 12) {
      var w = 0.33;
      if (heightOf(w) > 0.9) w *= 0.9 / heightOf(w);
      final h = heightOf(w);
      final center = Offset(a.dx.clamp(w / 2, 1 - w / 2), a.dy.clamp(h / 2, 1 - h / 2));
      final r = Rect.fromCenter(center: center, width: w, height: h);
      return [r.topLeft, r.bottomRight];
    }
    var w = frame.width;
    if (heightOf(w) > frame.height) w *= frame.height / heightOf(w);
    return [frame.topLeft, frame.topLeft + Offset(w, heightOf(w))];
  }

  // ---------- Objects ----------

  void _dragTo(Offset p) {
    final d = _drag!;
    final s = d.from;
    if (!d.resize) {
      return widget.actions!.preview(s.copyWith(points: [for (final o in s.points) o + p - d.at]));
    }
    final r = drawObjectRect(s, _size);
    final to = Offset(p.dx * _size.width, p.dy * _size.height);
    // Along the diagonal, proportions are kept.
    final k = max(0.1, max((to.dx - r.left) / max(1, r.width), (to.dy - r.top) / max(1, r.height)));
    if (s.tool == DrawTool.text) {
      final size = (s.style.size * k).clamp(6, 300).roundToDouble();
      widget.actions!.preview(s.copyWith(style: s.style.copyWith(size: size)));
    } else {
      final end = r.topLeft + (r.bottomRight - r.topLeft) * k;
      widget.actions!.preview(s.copyWith(points: [_norm(r.topLeft, clamp: false), _norm(end, clamp: false)]));
    }
  }

  void _dragEnd() {
    final from = _drag!.from;
    _drag = null;
    final now = widget.board.find(from.id);
    if (now == null) return;
    final same = now.style.size == from.style.size && (now.points.first - from.points.first).distance == 0;
    if (!same || now.points.last != from.points.last) widget.actions!.change(from, now);
  }

  // ---------- Text ----------

  void _edit(DrawStroke s) {
    _text.text = s.text;
    _text.selection = TextSelection.collapsed(offset: s.text.length);
    setState(() => _editing = s);
    WidgetsBinding.instance.addPostFrameCallback((_) => _textFocus.requestFocus());
  }

  void _commitText({bool cancel = false}) {
    final s = _editing;
    if (s == null || !mounted) return;
    final text = _text.text.trimRight();
    setState(() => _editing = null);
    final a = widget.actions;
    if (cancel || a == null) return;
    final old = widget.board.find(s.id);
    if (text.trim().isEmpty) {
      if (old != null) a.remove(old);
      return;
    }
    if (old != null) {
      if (text != old.text) a.change(old, old.copyWith(text: text));
      return;
    }
    a.draw(s.copyWith(text: text, done: true));
    // A new text is selected at once: its look can be changed or it can be
    // moved.
    setState(() => _selected = s.id);
  }

  // ---------- Keys ----------

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    final a = widget.actions;
    if (a == null || e is! KeyDownEvent || _editing != null) return KeyEventResult.ignored;
    final ctrl = HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed;
    final selected = _selected == null ? null : widget.board.find(_selected!);
    // Physical keys: Ctrl+Z is the same key in any layout.
    switch (e.physicalKey) {
      case PhysicalKeyboardKey.keyZ when ctrl:
        a.undo();
      case PhysicalKeyboardKey.keyV when ctrl:
        a.pasteImage();
      case PhysicalKeyboardKey.escape when widget.placing != null:
        a.cancelImage();
      case PhysicalKeyboardKey.escape || PhysicalKeyboardKey.enter when _pen.inPath:
        _pen.finish();
      case PhysicalKeyboardKey.escape when selected != null:
        setState(() => _selected = null);
      case PhysicalKeyboardKey.delete || PhysicalKeyboardKey.backspace when selected != null && !selected.locked:
        a.remove(selected);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ---------- Look ----------

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _size = box.biggest;
      final paint = RepaintBoundary(
        child: CustomPaint(size: _size, painter: _BoardPainter(this, _frame), isComplex: true),
      );
      if (widget.actions == null) return IgnorePointer(child: paint);
      return Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MouseRegion(
              cursor: _tool == DrawTool.move && widget.placing == null
                  ? SystemMouseCursors.basic
                  : _tool == DrawTool.text
                  ? SystemMouseCursors.text
                  : SystemMouseCursors.precise,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _down,
                onPointerMove: _move,
                onPointerHover: _move,
                onPointerUp: _up,
                onPointerCancel: (_) => _pen.finish(),
                // The tile under the canvas must not take clicks.
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  onSecondaryTap: () {},
                  onPanStart: (_) {},
                  onDoubleTap: _tool == DrawTool.poly ? _pen.finish : null,
                  child: paint,
                ),
              ),
            ),
            ..._overlays(context),
          ],
        ),
      );
    },
  );

  List<Widget> _overlays(BuildContext context) {
    if (_editing case final s?) return [_editor(context, s)];
    final s = _selected == null ? null : widget.board.find(_selected!);
    return s == null ? const [] : _selection(context, s);
  }

  Widget _editor(BuildContext context, DrawStroke s) {
    final fs = max(6.0, s.style.size * _size.width / 1000);
    final pad = s.style.background == null ? 0.0 : fs * 0.4;
    final style = drawTextStyle(s.style, s.color, fs);
    final left = s.points.first.dx * _size.width;
    return Positioned(
      left: left,
      top: s.points.first.dy * _size.height,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () => _commitText(cancel: true),
          const SingleActivator(LogicalKeyboardKey.enter): _commitText,
        },
        child: Container(
          constraints: BoxConstraints(minWidth: 40, maxWidth: max(60, _size.width - left)),
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: s.style.background == null ? null : Color(s.style.background!),
            border: Border.all(color: context.tokens.colors.accent),
          ),
          child: IntrinsicWidth(
            child: TextField(
              controller: _text,
              focusNode: _textFocus,
              maxLines: null,
              maxLength: DrawStroke.textLimit,
              style: style,
              cursorColor: style.color,
              decoration: InputDecoration.collapsed(
                hintText: L10n.of(context).drawTextHint,
                hintStyle: style.copyWith(color: style.color!.withValues(alpha: 0.5)),
              ).copyWith(counterText: ''),
            ),
          ),
        ),
      ),
    );
  }

  /// A frame with a pin and a resize handle, with the properties under it.
  List<Widget> _selection(BuildContext context, DrawStroke s) {
    final l = L10n.of(context);
    final c = context.tokens.colors;
    final a = widget.actions!;
    final r = drawObjectRect(s, _size);
    Widget knob({required Widget child, required String tooltip, required Color color}) => Tooltip(
      message: tooltip,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: c.accent),
        ),
        child: child,
      ),
    );
    final below = r.bottom + 12 + 96 < _size.height;
    return [
      Positioned.fromRect(
        rect: r.inflate(3),
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: s.locked ? c.warning : c.accent, width: 1.5)),
          ),
        ),
      ),
      Positioned(
        left: r.left - 14,
        top: r.top - 14,
        child: GestureDetector(
          onTap: () => a.change(s, s.copyWith(locked: !s.locked)),
          child: knob(
            tooltip: s.locked ? l.drawUnlock : l.drawLock,
            color: s.locked ? c.warning : c.surfaceRaised,
            child: Icon(AppIcons.pin, size: 13, color: c.textStrong),
          ),
        ),
      ),
      if (!s.locked)
        Positioned(
          left: r.right - 8,
          top: r.bottom - 8,
          child: Listener(
            onPointerDown: (_) => _drag = (from: s, at: _norm(r.bottomRight, clamp: false), resize: true),
            onPointerMove: (e) {
              final box = this.context.findRenderObject()! as RenderBox;
              if (_drag != null) _dragTo(_norm(box.globalToLocal(e.position), clamp: false));
            },
            onPointerUp: (_) {
              if (_drag != null) _dragEnd();
            },
            child: GestureDetector(
              onPanStart: (_) {},
              child: MouseRegion(
                cursor: SystemMouseCursors.resizeUpLeftDownRight,
                child: knob(tooltip: l.drawResize, color: c.accent, child: const SizedBox.shrink()),
              ),
            ),
          ),
        ),
      Positioned(
        left: r.left.clamp(0, max(0, _size.width - 340)),
        top: below ? r.bottom + 16 : null,
        bottom: below ? null : max(8, _size.height - r.top + 16).clamp(8, max(8, _size.height - 60)).toDouble(),
        child: AppDrawObjectPanel(
          key: ValueKey(s.id),
          stroke: s,
          onChange: a.change,
          onEdit: s.tool == DrawTool.text && !s.locked ? () => _edit(s) : null,
          onDelete: s.locked ? null : () => a.remove(s),
        ),
      ),
    ];
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.state, Listenable repaint)
    : board = state.widget.board,
      background = state.widget.background,
      super(repaint: repaint);

  final _AppDrawSurfaceState state;
  final DrawBoard board;
  final bool background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    if (background) paintDrawBackground(canvas, size, board.background);
    paintBoard(canvas, size, board, cache: state._cache, shadows: !background, hidden: state._editing);
    if (state._frameOf case final f?) paintStroke(canvas, size, f);
    for (final s in board.strokes) {
      if (state._labelled(s)) paintDrawAuthor(canvas, size, s, state.widget.nameOf!(s.author));
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) => true;
}
