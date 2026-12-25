import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../../ui/kit/kit.dart';

double? _number(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
String _text(Object? v) => v == null ? '' : '$v';
Offset? _point(Object? v) => switch (v) {
  {'x': final num x, 'y': final num y} when x.isFinite && y.isFinite => Offset(x.toDouble(), y.toDouble()),
  [final num x, final num y] when x.isFinite && y.isFinite => Offset(x.toDouble(), y.toDouble()),
  _ => null,
};
List<Object?> _list(Object? v) => v is List ? v : const [];

/// How deep a window may be nested, and how much of it is drawn.
const _depthMax = 20;
const _childrenMax = 500;

/// Draws what an extension has described, from the parts of the app. Unknown
/// nodes are skipped. There is nothing here that opens links, reads files or
/// looks like a password field.
class ExtensionView extends StatelessWidget {
  const ExtensionView({super.key, required this.node, required this.onCall, this.depth = 0});

  final Object? node;

  /// A press: which function of the extension to call and with what.
  final void Function(Object? call, List<Object?> args) onCall;
  final int depth;

  /// Whether something can be typed in the window.
  static bool hasInput(Object? node, [int depth = 0]) => switch (node) {
    {'kind': 'input'} => true,
    {'children': final List<Object?> all} when depth < _depthMax => all.any((n) => hasInput(n, depth + 1)),
    _ => false,
  };

  Widget _child(Object? n) => ExtensionView(node: n, onCall: onCall, depth: depth + 1);

  @override
  Widget build(BuildContext context) {
    final n = node;
    if (depth > _depthMax) return const SizedBox.shrink();
    if (n is List) return _column(n);
    if (n is! Map<String, dynamic>) return n == null ? const SizedBox.shrink() : AppText(_text(n));
    final title = _text(n['title']);
    void call(String name, [List<Object?> args = const []]) => onCall(n[name], args);
    return switch (n['kind']) {
      'column' => _column(_list(n['children'])),
      'row' => Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [for (final c in _list(n['children']).take(_childrenMax)) _child(c)],
      ),
      'text' => switch (n['style']) {
        'title' => AppText.heading(_text(n['text'])),
        'muted' => AppText.muted(_text(n['text'])),
        'small' => AppText.caption(_text(n['text'])),
        _ => AppText(_text(n['text'])),
      },
      'divider' => const AppDivider(),
      'button' => AppButton(
        label: title,
        variant: switch (n['style']) {
          'main' => AppButtonVariant.primary,
          'danger' => AppButtonVariant.danger,
          _ => AppButtonVariant.secondary,
        },
        onPressed: n['disabled'] == true ? null : () => call('onPress'),
      ),
      'toggle' => AppCheckbox(value: n['value'] == true, label: title, onChanged: (v) => call('onChange', [v])),
      'slider' => _Slider(node: n, title: title, onChanged: (v) => call('onChange', [v])),
      'choice' => _choice(n, title, (v) => call('onChange', [v])),
      'input' => _Input(node: n, title: title, onCall: onCall),
      'image' => _Image(node: n),
      'pad' => _Dragged<Offset>(
        value: _point(n['value']),
        onChanged: (p) => call('onMove', [p.dx, p.dy]),
        builder: (value, move) => AppPad(
          value: value,
          aspect: _number(n['aspect']) ?? 1.4,
          marks: [
            for (final m in _list(n['marks']).take(50))
              if (_point(m) case final at?)
                if (m is Map) AppPadMark(at: at, label: _text(m['label']), icon: _text(m['icon'])),
          ],
          onChanged: move,
        ),
      ),
      'canvas' => AppShapes(
        size: Size((_number(n['width']) ?? 300).clamp(1, 2000), (_number(n['height']) ?? 200).clamp(1, 2000)),
        shapes: [for (final s in _list(n['shapes']).take(5000)) ?_shape(s)],
        onTap: n['onTap'] == null ? null : (p) => call('onTap', [p.dx, p.dy]),
      ),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _column(List<Object?> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: [
      for (final c in children.take(_childrenMax))
        if (c is Map && c['kind'] == 'button')
          Align(alignment: AlignmentDirectional.centerStart, child: _child(c))
        else
          _child(c),
    ],
  );

  /// Options are texts or `{value, title}`.
  Widget _choice(Map<String, dynamic> n, String title, ValueChanged<Object?> onChanged) {
    final select = AppSelect<Object?>(
      value: n['value'],
      options: [
        for (final o in _list(n['options']).take(200)) o is Map ? (o['value'], _text(o['title'])) : (o, _text(o)),
      ],
      onChanged: onChanged,
    );
    return title.isEmpty
        ? select
        : AppSettingRow(
            title: title,
            control: SizedBox(width: 180, child: select),
          );
  }

  static AppShape? _shape(Object? s) {
    if (s is! Map<String, dynamic>) return null;
    final at = _point(s) ?? Offset.zero;
    final color = parseColorHex('${s['color']}');
    final width = (_number(s['line']) ?? 0).clamp(0.0, 100.0);
    return switch (s['kind']) {
      'rect' => AppShape(
        AppShapeKind.rect,
        points: [at],
        size: Size(_number(s['width']) ?? 0, _number(s['height']) ?? 0),
        radius: _number(s['radius']) ?? 0,
        color: color,
        width: width,
      ),
      'circle' => AppShape(
        AppShapeKind.circle,
        points: [at],
        radius: _number(s['radius']) ?? 0,
        color: color,
        width: width,
      ),
      'line' => AppShape(
        AppShapeKind.line,
        points: [for (final p in _list(s['points']).take(5000)) ?_point(p)],
        color: color,
        width: width == 0 ? 2 : width,
      ),
      'text' => AppShape(
        AppShapeKind.text,
        points: [at],
        radius: (_number(s['size']) ?? 14).clamp(4, 200),
        color: color,
        text: _text(s['text']),
      ),
      _ => null,
    };
  }
}

/// The knob follows the mouse at once, the extension answers a little later.
/// Something moved with the mouse. It moves at once and by itself: the extension answers later than
/// the mouse goes on, and a mouse tells about itself up to a thousand times a second. So the
/// extension hears about the last place only, as often as it can keep up with, and its own value
/// counts again once the hand has stopped.
class _Dragged<T extends Object> extends StatefulWidget {
  const _Dragged({required this.value, required this.onChanged, required this.builder});

  final T? value;
  final ValueChanged<T> onChanged;
  final Widget Function(T? value, ValueChanged<T> move) builder;

  @override
  State<_Dragged<T>> createState() => _DraggedState<T>();
}

class _DraggedState<T extends Object> extends State<_Dragged<T>> {
  static const _often = Duration(milliseconds: 40);
  static const _stopped = Duration(milliseconds: 400);

  /// Where the hand has moved it.
  T? _moved;

  /// Not told yet.
  T? _next;
  Timer? _pause;
  Timer? _rest;

  void _move(T to) {
    setState(() => _moved = to);
    _next = to;
    if (_pause == null) _tell();
    _rest?.cancel();
    _rest = Timer(_stopped, () => setState(() => _moved = null));
  }

  void _tell() {
    final next = _next;
    _next = null;
    _pause = next == null ? null : Timer(_often, _tell);
    if (next != null) widget.onChanged(next);
  }

  @override
  void dispose() {
    _pause?.cancel();
    _rest?.cancel();
    // The window is closed right after a move: the last place still counts.
    if (_next case final next?) widget.onChanged(next);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_moved ?? widget.value, _move);
}

class _Slider extends StatelessWidget {
  const _Slider({required this.node, required this.title, required this.onChanged});

  final Map<String, dynamic> node;
  final String title;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final n = node;
    final min = _number(n['min']) ?? 0;
    final max = _number(n['max']) ?? 1;
    if (max <= min) return const SizedBox.shrink();
    final step = _number(n['step']);
    final steps = step == null || step <= 0 ? null : ((max - min) / step).round().clamp(1, 1000);
    final slider = _Dragged<double>(
      value: _number(n['value']),
      onChanged: onChanged,
      builder: (now, move) {
        final value = (now ?? min).clamp(min, max);
        return AppSlider(
          value: value,
          min: min,
          max: max,
          divisions: steps,
          label: _text(n['label'] ?? (value == value.roundToDouble() ? value.round() : value.toStringAsFixed(2))),
          onChanged: move,
        );
      },
    );
    return title.isEmpty
        ? slider
        : AppSettingRow(
            title: title,
            control: SizedBox(width: 180, child: slider),
          );
  }
}

class _Input extends StatefulWidget {
  const _Input({required this.node, required this.title, required this.onCall});

  final Map<String, dynamic> node;
  final String title;
  final void Function(Object? call, List<Object?> args) onCall;

  @override
  State<_Input> createState() => _InputState();
}

class _InputState extends State<_Input> {
  late final _text = TextEditingController(text: '${widget.node['value'] ?? ''}');

  @override
  void didUpdateWidget(_Input old) {
    super.didUpdateWidget(old);
    // Set by the extension, not an echo of what is being typed.
    final next = widget.node['value'];
    if (next != null && next != old.node['value'] && '$next' != _text.text) _text.text = '$next';
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = (_number(widget.node['lines']) ?? 1).round().clamp(1, 12);
    return AppTextField(
      controller: _text,
      label: widget.title.isEmpty ? null : widget.title,
      hint: _or(widget.node['hint']),
      minLines: lines,
      maxLines: lines,
      maxLength: 20000,
      onChanged: (v) => widget.onCall(widget.node['onChange'], [v]),
      onSubmitted: (v) => widget.onCall(widget.node['onSubmit'], [v]),
    );
  }

  static String? _or(Object? v) => v == null ? null : '$v';
}

/// Only pictures that are inside the extension: an address would tell a site
/// who is looking.
class _Image extends StatefulWidget {
  const _Image({required this.node});

  final Map<String, dynamic> node;

  @override
  State<_Image> createState() => _ImageState();
}

class _ImageState extends State<_Image> {
  String? _of;
  Uint8List? _bytes;

  @override
  Widget build(BuildContext context) {
    final src = _text(widget.node['src']);
    if (src != _of) {
      _of = src;
      try {
        _bytes = src.startsWith('data:image/') ? base64Decode(src.substring(src.indexOf(',') + 1)) : null;
      } on FormatException {
        _bytes = null;
      }
    }
    final bytes = _bytes;
    if (bytes == null) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Image.memory(
        bytes,
        width: _number(widget.node['width'])?.clamp(1, 2000),
        height: _number(widget.node['height'])?.clamp(1, 2000),
        cacheWidth: 1200,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}
