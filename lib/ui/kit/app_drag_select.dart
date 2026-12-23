import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Marks by which [AppDragSelect] knows what is under the mouse.
enum AppDragZone {
  /// Text: while dragging within one message, this selects text.
  text,

  /// Has its own dragging (a slider): do not select rows.
  own,
}

class _Item {
  const _Item(this.id);
  final String id;
}

/// A row that can be selected by dragging.
class AppDragItem extends StatelessWidget {
  const AppDragItem({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      MetaData(metaData: _Item(id), behavior: HitTestBehavior.translucent, child: child);
}

/// A list whose rows are selected by dragging the mouse with the button
/// pressed.
///
/// Started on text: it is selected until the mouse moves to a neighbouring row.
/// Started on an already selected row: the selection is removed. At the edge
/// the list scrolls by itself.
class AppDragSelect extends StatefulWidget {
  const AppDragSelect({
    super.key,
    required this.ids,
    required this.selected,
    required this.onChanged,
    required this.controller,
    required this.child,
  });

  /// All selectable rows in order.
  final List<String> ids;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  /// Scrolling of a list that grows from the bottom up.
  final ScrollController controller;
  final Widget child;

  @override
  State<AppDragSelect> createState() => _AppDragSelectState();
}

class _AppDragSelectState extends State<AppDragSelect> {
  int? _pointer;
  Offset _from = Offset.zero;
  Offset _at = Offset.zero;
  String? _start;
  bool _text = false;
  bool _active = false;
  Set<String> _was = const {};
  Timer? _scroll;

  (String?, AppDragZone?) _under(Offset global) {
    final hits = HitTestResult();
    WidgetsBinding.instance.hitTestInView(hits, global, View.of(context).viewId);
    String? id;
    AppDragZone? zone;
    for (final h in hits.path) {
      final t = h.target;
      if (t is! RenderMetaData) continue;
      final data = t.metaData;
      if (data is _Item) id ??= data.id;
      if (data is AppDragZone) zone ??= data;
    }
    return (id, zone);
  }

  void _down(PointerDownEvent e) {
    if (e.kind != PointerDeviceKind.mouse || e.buttons != kPrimaryButton) return;
    final (id, zone) = _under(e.position);
    if (id == null || zone == AppDragZone.own || !widget.ids.contains(id)) return;
    _pointer = e.pointer;
    _from = _at = e.position;
    _start = id;
    _text = zone == AppDragZone.text;
    _active = false;
    _was = widget.selected;
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    _at = e.position;
    if (!_active) {
      // Less than this is a click, the row itself handles it.
      if ((_at - _from).distance <= kTouchSlop) return;
      if (_text && widget.selected.isEmpty) {
        final id = _under(_at).$1;
        if (id == null || id == _start) return;
      }
      _active = true;
      // The started text selection is no longer needed.
      FocusManager.instance.primaryFocus?.unfocus();
    }
    _apply();
    _edge();
  }

  void _apply() {
    final box = context.findRenderObject()! as RenderBox;
    final area = box.localToGlobal(Offset.zero) & box.size;
    // The mouse left the list: take the nearest row at the edge.
    final id = _under(Offset(_at.dx.clamp(area.left + 1, area.right - 1), _at.dy.clamp(area.top + 1, area.bottom - 1)))
        .$1;
    final a = widget.ids.indexOf(_start!);
    final b = id == null ? -1 : widget.ids.indexOf(id);
    if (a < 0 || b < 0) return;
    final range = widget.ids.sublist(min(a, b), max(a, b) + 1).toSet();
    final next = _was.contains(_start) ? _was.difference(range) : _was.union(range);
    if (next.length != widget.selected.length || !next.containsAll(widget.selected)) widget.onChanged(next);
  }

  /// How far to scroll per step if the mouse is at the edge.
  double get _speed {
    final box = context.findRenderObject()! as RenderBox;
    final y = box.globalToLocal(_at).dy;
    if (y < 30) return 14;
    if (y > box.size.height - 30) return -14;
    return 0;
  }

  void _edge() {
    if (_speed == 0) return _stopScroll();
    _scroll ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!widget.controller.hasClients) return;
      final p = widget.controller.position;
      final to = (p.pixels + _speed).clamp(p.minScrollExtent, p.maxScrollExtent);
      if (to == p.pixels) return;
      p.jumpTo(to);
      _apply();
    });
  }

  void _stopScroll() {
    _scroll?.cancel();
    _scroll = null;
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    _stopScroll();
  }

  @override
  void dispose() {
    _stopScroll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: widget.child,
  );
}
