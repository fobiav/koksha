import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'app_feel.dart';
import 'feel_scene.dart';

/// A field whose letters fly out while they are typed. A letter in the air is not seen in the field.
class AppFeelField extends StatefulWidget {
  const AppFeelField({super.key, required this.controller, required this.focusNode, required this.child});

  final TextEditingController controller;
  final FocusNode focusNode;
  final Widget child;

  @override
  State<AppFeelField> createState() => _AppFeelFieldState();
}

class _AppFeelFieldState extends State<AppFeelField> {
  /// Letters at the end of a big paste fly, the rest just appear.
  static const _most = 5;

  late List<String> _chars = widget.controller.text.characters.toList();
  final _flying = <(int, FeelLetter)>[];
  final _air = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(AppFeelField old) {
    super.didUpdateWidget(old);
    if (old.controller == widget.controller) return;
    old.controller.removeListener(_changed);
    widget.controller.addListener(_changed);
    _chars = widget.controller.text.characters.toList();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _air.dispose();
    super.dispose();
  }

  RenderEditable? get _editable {
    final e = widget.focusNode.context?.findAncestorStateOfType<EditableTextState>()?.renderEditable;
    return e != null && e.attached && e.hasSize ? e : null;
  }

  void _changed() {
    final feel = AppFeel.maybeOf(context);
    final value = widget.controller.value;
    if (feel == null) {
      _chars = const [];
      return;
    }
    final now = value.text.characters.toList();
    final before = _chars.isEmpty && now.length > 1 ? null : _chars;
    _chars = now;
    // The text was put by the app (a draft, an edit) or taken away by sending.
    if (before == null ||
        !value.selection.isValid ||
        !widget.focusNode.hasFocus ||
        (now.isEmpty && before.length > 1)) {
      _flying.clear();
      return;
    }
    var start = 0;
    while (start < before.length && start < now.length && before[start] == now[start]) {
      start++;
    }
    var end = 0;
    while (end < before.length - start &&
        end < now.length - start &&
        before[before.length - 1 - end] == now[now.length - 1 - end]) {
      end++;
    }
    final gone = before.length - end - start;
    final fresh = now.length - end - start;
    if (gone == 0 && fresh == 0) return;
    if (gone > 0) {
      if (fresh == 0) _erased(feel, before, start, start + gone);
      _flying.removeWhere((f) => f.$1 >= start && f.$1 < start + gone);
    }
    for (final (i, f) in _flying.indexed) {
      if (f.$1 >= start) _flying[i] = (f.$1 + fresh - gone, f.$2);
    }
    if (fresh == 0) return;
    // The place is known when the field has been laid out with the new text.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || AppFeel.maybeOf(context) != feel || _chars.length < start + fresh) return;
      for (var i = start + (fresh > _most ? fresh - _most : 0); i < start + fresh; i++) {
        final at = _rectOf(feel, _chars, i);
        if (at == null) continue;
        final letter = feel.typed(_chars[i], at);
        if (letter == null) continue;
        letter.onLanded = () {
          if (mounted) _air.value++;
        };
        _flying.add((i, letter));
      }
      _air.value++;
    });
  }

  /// The old text is still laid out, so the letters fall from where they were.
  void _erased(AppFeelState feel, List<String> chars, int from, int to) {
    const most = 6;
    feel.erased([
      for (var i = to - from > most ? to - most : from; i < to; i++)
        if (_rectOf(feel, chars, i) case final at?) (chars[i], at),
    ]);
  }

  static TextSelection _place(List<String> chars, int index) {
    var at = 0;
    for (var i = 0; i < index; i++) {
      at += chars[i].length;
    }
    return TextSelection(baseOffset: at, extentOffset: at + chars[index].length);
  }

  Rect? _rectOf(AppFeelState feel, List<String> chars, int index) {
    final e = _editable;
    if (e == null) return null;
    final box = e.getBoxesForSelection(_place(chars, index)).firstOrNull;
    return box == null ? null : feel.rectAt(e, box.toRect());
  }

  /// The places of the letters in the air, in the coordinates of [field].
  List<Rect> _holes(RenderBox field) {
    _flying.removeWhere((f) => f.$2.done);
    final e = _flying.isEmpty ? null : _editable;
    if (e == null) return const [];
    final to = e.getTransformTo(field);
    return [
      for (final (i, _) in _flying)
        if (i < _chars.length)
          for (final b in e.getBoxesForSelection(_place(_chars, i))) MatrixUtils.transformRect(to, b.toRect()),
    ];
  }

  @override
  Widget build(BuildContext context) => _Holes(holes: _holes, air: _air, child: widget.child);
}

/// Does not draw the given places of [child].
class _Holes extends SingleChildRenderObjectWidget {
  const _Holes({required this.holes, required this.air, super.child});

  final List<Rect> Function(RenderBox field) holes;

  /// Changes when a letter goes up and when it lands.
  final Listenable air;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderHoles(holes, air);

  @override
  void updateRenderObject(BuildContext context, _RenderHoles renderObject) => renderObject.holes = holes;
}

class _RenderHoles extends RenderProxyBox {
  _RenderHoles(this.holes, this._air);

  List<Rect> Function(RenderBox field) holes;
  final Listenable _air;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _air.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _air.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final hidden = holes(this);
    if (hidden.isEmpty) return super.paint(context, offset);
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    for (final r in hidden) {
      path.addRect(r);
    }
    context.pushClipPath(needsCompositing, offset, Offset.zero & size, path, super.paint);
  }
}
