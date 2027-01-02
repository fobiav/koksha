// Participants' drawings over the screen or window I share: for them the
// drawings lie on the stream picture, for me right on the desktop, in a
// transparent window of the core (Windows only so far). The same code draws
// them as the canvas in the app, the core only holds the picture in place.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart'
    show
        BoardPatches,
        DrawBoard,
        DrawPen,
        DrawStroke,
        DrawTool,
        drawObjectRect,
        drawingAt,
        movedDrawing,
        pictureCorners,
        resizedDrawing,
        sameDrawingPlace,
        storeDrawText;
import '../language.dart';
import '../log.dart';
import '../rust/bridge/api/input.dart' as input;
import '../rust/bridge/api/overlay.dart' as bridge;
import '../windows/windows.dart';
import 'calls.dart';

/// The drawings window (the core; a fake in tests).
abstract interface class ScreenOverlay {
  /// Show a board over the source and follow its changes.
  void show(ScreenSource source, DrawBoard board);
  void hide();

  /// The drawing in a frame: selected right on the screen.
  void select(String? id);

  /// Size of the source in pixels, `null` if it is gone.
  ui.Size? sizeOf(ScreenSource source);

  /// Whether this system can draw right on the screen.
  bool get supported;

  /// Catch the mouse over the shared source: points as fractions 0…1. The
  /// stream ends on Esc, the right button or the end of sharing.
  Stream<OverlayPoint> pen(ScreenSource source);
  void penStop();

  /// Ctrl+Shift+D in any program.
  Stream<void> hotkey();
  void hotkeyStop();

  /// Which keys (USB HID codes) are held now, in any program.
  List<bool> keysDown(List<int> keys);
}

enum OverlayPointKind { down, move, up }

class OverlayPoint {
  const OverlayPoint(this.kind, this.at);

  final OverlayPointKind kind;
  final ui.Offset at;
}

/// Follows a board and hands over the parts of its picture that have changed, at most 60 times a
/// second: the next one waits for the previous one.
class BoardFeed {
  BoardFeed(
    this.board, {
    required this.size,
    required this.onStart,
    required this.onPart,
    this.format = ui.ImageByteFormat.rawRgba,
  }) {
    board.addListener(_changed);
    _watch = Timer.periodic(_follow, (_) {
      if (size() != _patches?.size) _changed();
    });
    _changed();
  }

  static const _frame = Duration(milliseconds: 16);

  /// The window could have been resized: check the size even without new drawings.
  static const _follow = Duration(milliseconds: 300);

  final DrawBoard board;

  /// The size of the whole picture now, `null` if there is nothing under it.
  final ui.Size? Function() size;

  /// The picture begins anew, for example its size is another.
  final void Function() onStart;
  final void Function(bridge.OverlayPart part) onPart;
  final ui.ImageByteFormat format;

  Timer? _next;
  late final Timer _watch;
  bool _busy = false;
  bool _dirty = false;
  bool _closed = false;
  BoardPatches? _patches;
  String? _selected;

  /// The drawing in a frame.
  void select(String? id) {
    if (id == _selected) return;
    _selected = id;
    _changed();
  }

  void close() {
    _closed = true;
    board.removeListener(_changed);
    _next?.cancel();
    _watch.cancel();
  }

  void _changed() {
    _dirty = true;
    if (!_busy) _next ??= Timer(_frame, _paint);
  }

  Future<void> _paint() async {
    _next = null;
    final area = size();
    if (area == null) return;
    if (_patches?.size != area) {
      _patches = BoardPatches(board, area);
      onStart();
    }
    final patches = _patches!;
    _busy = true;
    _dirty = false;
    try {
      board.dropFaded();
      final part = await patches.next(selected: _selected == null ? null : board.find(_selected!));
      if (part == null) return;
      final (image, at) = part;
      final data = await image.toByteData(format: format);
      if (data != null && !_closed) {
        onPart(
          bridge.OverlayPart(
            canvasWidth: area.width.round(),
            canvasHeight: area.height.round(),
            x: at.dx.round(),
            y: at.dy.round(),
            width: image.width,
            height: image.height,
            rgba: data.buffer.asUint8List(),
            empty: patches.empty,
          ),
        );
      }
      image.dispose();
    } finally {
      _busy = false;
      // The pointer trail fades even without new points.
      if (!_closed && (_dirty || board.fading)) _next ??= Timer(_frame, _paint);
    }
  }
}

class RustScreenOverlay implements ScreenOverlay {
  ScreenSource? _source;
  BoardFeed? _feed;
  bool _onScreen = false;

  @override
  void show(ScreenSource source, DrawBoard board) {
    if (!supported || (source.id == _source?.id && identical(board, _feed?.board))) return;
    hide();
    _source = source;
    _feed = BoardFeed(
      board,
      size: () => sizeOf(source),
      onStart: _clear,
      onPart: (part) {
        final ok = bridge.overlayShow(sourceId: source.id, window: source.window, change: part);
        if (!_onScreen) _report(source, '${part.canvasWidth}x${part.canvasHeight}', ok);
        _onScreen = true;
      },
    );
  }

  @override
  void hide() {
    _feed?.close();
    _feed = _source = null;
    _clear();
  }

  /// The picture of the old source must not stay, and the new one starts from a clean window.
  void _clear() {
    if (_onScreen) bridge.overlayHide();
    _onScreen = false;
  }

  @override
  void select(String? id) => _feed?.select(id);

  @override
  bool get supported => bridge.overlaySupported();

  @override
  Stream<OverlayPoint> pen(ScreenSource source) async* {
    await for (final p in bridge.overlayPointer(sourceId: source.id, window: source.window)) {
      final kind = switch (p.kind) {
        bridge.PointerKind.down => OverlayPointKind.down,
        bridge.PointerKind.move => OverlayPointKind.move,
        bridge.PointerKind.up => OverlayPointKind.up,
        bridge.PointerKind.stop => null,
      };
      if (kind == null) return;
      yield OverlayPoint(kind, ui.Offset(p.x, p.y));
    }
  }

  @override
  void penStop() => bridge.overlayPointerStop();

  @override
  Stream<void> hotkey() => bridge.overlayHotkey();

  @override
  void hotkeyStop() => bridge.overlayHotkeyStop();

  @override
  List<bool> keysDown(List<int> keys) => input.keysDown(hids: keys);

  @override
  ui.Size? sizeOf(ScreenSource source) {
    final area = input.sourceSize(sourceId: source.id, window: source.window);
    return area == null ? null : ui.Size(area.width.toDouble(), area.height.toDouble());
  }

  /// For the log: why the drawings may be not seen or get into the stream.
  void _report(ScreenSource source, String area, bool shown) => Timer(
    const Duration(seconds: 1),
    () => appLog.add(
      'Overlay',
      '${source.window ? 'window' : 'screen'} ${source.id}, $area, '
          '${shown ? 'shown' : 'failed'}, ${bridge.overlayExcluded() ? 'kept out of the stream' : 'gets into the stream'}',
    ),
  );
}

final screenOverlayProvider = Provider<ScreenOverlay>((ref) => RustScreenOverlay());

/// What I share now and the board of drawings over it, `null` while I share nothing.
final sharedScreenProvider = Provider<(ScreenSource, DrawBoard)?>((ref) {
  ref
    ..watch(activeCallProvider.select((c) => (c?.call.callId, c?.screenOn, c?.sharing, c?.sharedId)))
    ..watch(drawingProvider.select((d) => d.used));
  final source = ref.read(activeCallProvider.notifier).sharedSource;
  final me = ref.read(activeCallProvider)?.participants.where((p) => p.local).firstOrNull?.identity;
  if (me == null || source == null) return null;
  return (source, ref.read(drawingProvider.notifier).board(screenBoard(me)));
});

/// Keeps the drawings over the shared screen; lives as long as the app runs.
final screenDrawingsProvider = Provider<void>((ref) {
  final overlay = ref.watch(screenOverlayProvider);
  ref.listen(sharedScreenProvider, fireImmediately: true, (before, now) {
    if (now != null) {
      overlay.show(now.$1, now.$2);
    } else if (before != null) {
      overlay.hide();
    }
  });
  ref.listen(screenSelectionProvider, (_, id) => overlay.select(id));
  ref.onDispose(overlay.hide);
});

/// The drawing selected right on the screen.
class ScreenSelection extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

final screenSelectionProvider = NotifierProvider<ScreenSelection, String?>(ScreenSelection.new);

/// The text being typed right on the screen (the keyboard is in the panel above it).
class ScreenText extends Notifier<DrawStroke?> {
  @override
  DrawStroke? build() => null;

  void set(DrawStroke? s) => state = s;
}

final screenTextProvider = NotifierProvider<ScreenText, DrawStroke?>(ScreenText.new);

/// While drawing on the screen: the ordinary mouse is on, clicks go to the programs under the panel.
class ScreenMouse extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) => state = on;
}

final screenMouseProvider = NotifierProvider<ScreenMouse, bool>(ScreenMouse.new);

/// Whether I am drawing right on my screen, above all programs. Turned on by
/// the button on the call panel or Ctrl+Shift+D while sharing; lives as long as
/// the app runs.
class ScreenPen extends Notifier<bool> {
  StreamSubscription<OverlayPoint>? _points;
  StreamSubscription<void>? _hotkey;
  late DrawPen _pen;
  late BoardActions _actions;

  /// The drawing being moved or resized and where it was taken.
  ({DrawStroke from, ui.Offset at, bool resize})? _drag;

  /// The last press on a drawing, for a double one.
  (String, DateTime)? _pressed;
  static const _double = Duration(milliseconds: 400);

  /// What the text was before it was opened for typing, `null`: a new one.
  DrawStroke? _before;

  ScreenOverlay get _overlay => ref.read(screenOverlayProvider);

  @override
  bool build() {
    ref.listen(activeCallProvider.select((c) => c?.screenOn ?? false), (_, sharing) => _watch(sharing));
    // Another window: the pen was over the old one.
    ref.listen(activeCallProvider.select((c) => c?.sharedId), (_, _) => stop());
    // A tool was chosen: the mouse draws again.
    ref.listen(drawingProvider.select((d) => d.brush.tool), (_, tool) {
      _endText();
      if (tool != DrawTool.move) _select(null);
      _mouse(false);
      _capture();
    });
    ref.listen(screenMouseProvider, (_, _) => _capture());
    final overlay = ref.read(screenOverlayProvider);
    ref.onDispose(() {
      _points?.cancel();
      _hotkey?.cancel();
      if (overlay.supported) {
        overlay
          ..penStop()
          ..hotkeyStop();
      }
    });
    return false;
  }

  bool get available => _overlay.supported && ref.read(activeCallProvider.notifier).sharedSource != null;

  void _watch(bool sharing) {
    _hotkey?.cancel();
    _hotkey = null;
    if (!_overlay.supported) return;
    if (sharing) {
      _hotkey = _overlay.hotkey().listen((_) => toggle());
    } else {
      _overlay.hotkeyStop();
      stop();
    }
  }

  void toggle() => state ? stop() : start();

  void start() {
    final source = ref.read(activeCallProvider.notifier).sharedSource;
    if (state || source == null || !_overlay.supported) return;
    final drawing = ref.read(drawingProvider.notifier);
    final board = screenBoard(drawing.me);
    void nothing() {}
    _actions = BoardActions(drawing, board, onPaste: nothing, onUndo: (_) {}, onImageError: nothing);
    // Someone has drawn already: most likely one wants to do something with it.
    if (!drawing.board(board).isEmpty) {
      drawing.setTool(DrawTool.move);
    } else if (ref.read(drawingProvider).brush.tool == DrawTool.move) {
      drawing.setTool(DrawTool.pen);
    }
    _pen = DrawPen(actions: () => _actions, brush: () => ref.read(drawingProvider).brush);
    state = true;
    _mouse(false);
    _capture();
    // The panel comes after the window that catches the mouse, to lie above it.
    Timer(const Duration(milliseconds: 200), () {
      if (ref.mounted && state) {
        ref
            .read(appWindowsProvider.notifier)
            .open(const PanelWindowTarget(PanelKind.pen), ref.read(l10nProvider).penPanel);
      }
    });
  }

  /// Catch the mouse over the screen while a tool is chosen.
  void _capture() {
    final source = ref.read(activeCallProvider.notifier).sharedSource;
    if (!state || source == null) return;
    // The keyboard is in the panel while a text is being typed.
    if (ref.read(screenMouseProvider) || ref.read(screenTextProvider) != null) return _release();
    _points ??= _overlay
        .pen(source)
        .listen(
          (p) => switch (p.kind) {
            _ when ref.read(drawingProvider).brush.tool == DrawTool.move => _move(p),
            OverlayPointKind.up when ref.read(drawingProvider).brush.tool == DrawTool.text => _write(p.at),
            _ when ref.read(drawingProvider).brush.tool == DrawTool.text => null,
            OverlayPointKind.down => _pen.down(p.at),
            OverlayPointKind.move => _pen.move(p.at),
            OverlayPointKind.up => _pen.up(),
          },
          // Esc or the right button drops the tool, the panel stays.
          onDone: () {
            _points = null;
            if (state) _mouse(true);
          },
        );
  }

  void _mouse(bool on) => ref.read(screenMouseProvider.notifier).set(on);

  void _select(String? id) => ref.read(screenSelectionProvider.notifier).set(id);

  /// My board and its size in pixels of the screen; `null` if the screen is gone.
  (DrawBoard, ui.Size)? _canvas() {
    final source = ref.read(activeCallProvider.notifier).sharedSource;
    final size = source == null ? null : _overlay.sizeOf(source);
    return size == null ? null : (ref.read(drawingProvider.notifier).board(_actions.name), size);
  }

  static DrawStroke? _hit(DrawBoard board, ui.Offset at, ui.Size size) =>
      drawingAt(board, ui.Offset(at.dx * size.width, at.dy * size.height), size);

  /// Take a drawing right on the screen: move it, resize it by the handle,
  /// open a text with a double click.
  void _move(OverlayPoint p) {
    final canvas = _canvas();
    if (canvas == null) return;
    final (board, size) = canvas;
    switch (p.kind) {
      case OverlayPointKind.down:
        final id = ref.read(screenSelectionProvider);
        final selected = id == null ? null : board.find(id);
        if (selected != null && !selected.locked) {
          final corner = drawObjectRect(selected, size).inflate(4).bottomRight;
          final from = ui.Offset(p.at.dx * size.width, p.at.dy * size.height) - corner;
          if (from.distance <= BoardPatches.knob + 6) {
            _drag = (from: selected, at: p.at, resize: true);
            return;
          }
        }
        final hit = _hit(board, p.at, size);
        final now = DateTime.now();
        final twice = _pressed?.$1 == hit?.id && now.difference(_pressed?.$2 ?? DateTime(0)) < _double;
        _pressed = hit == null ? null : (hit.id, now);
        _select(hit?.id);
        if (hit == null || hit.locked) return;
        if (twice && hit.tool == DrawTool.text) return _type(hit, before: hit);
        _drag = (from: hit, at: p.at, resize: false);
      case OverlayPointKind.move:
        if (_drag case final d?) {
          _actions.preview(d.resize ? resizedDrawing(d.from, p.at, size) : movedDrawing(d.from, p.at - d.at));
        }
      case OverlayPointKind.up:
        final from = _drag?.from;
        _drag = null;
        final now = from == null ? null : board.find(from.id);
        if (from != null && now != null && !sameDrawingPlace(now, from)) _actions.change(from, now);
    }
  }

  // ---------- Text ----------

  /// The text tool: a press opens a text under the mouse or starts a new one.
  void _write(ui.Offset at) {
    final canvas = _canvas();
    if (canvas == null) return;
    final hit = _hit(canvas.$1, at, canvas.$2);
    if (hit != null && hit.tool == DrawTool.text) {
      if (!hit.locked) _type(hit, before: hit);
      return;
    }
    _type(_pen.start(DrawTool.text, [at]).copyWith(style: ref.read(drawingProvider).brush.text, done: true));
  }

  /// Open the selected text for typing.
  void edit(DrawStroke s) => _type(s, before: s);

  void _type(DrawStroke s, {DrawStroke? before}) {
    _before = before;
    ref.read(screenTextProvider.notifier).set(s);
    _capture();
    ref
        .read(appWindowsProvider)
        .where((w) => w.target == const PanelWindowTarget(PanelKind.pen))
        .firstOrNull
        ?.window
        .activate();
  }

  /// What is typed is seen on the screen at once, for the others when it is
  /// done.
  void typed(DrawStroke s) {
    if (ref.read(screenTextProvider) == null) return;
    ref.read(screenTextProvider.notifier).set(s);
    if (s.text.isNotEmpty) _actions.preview(s);
  }

  void endText({bool keep = true}) {
    if (!_endText(keep: keep)) return;
    // Next it can be moved or its look changed.
    ref.read(drawingProvider.notifier).setTool(DrawTool.move);
    _capture();
  }

  bool _endText({bool keep = true}) {
    final s = ref.read(screenTextProvider);
    if (s == null) return false;
    ref.read(screenTextProvider.notifier).set(null);
    // From the preview back to what the others have.
    final board = ref.read(drawingProvider.notifier).board(_actions.name);
    if (_before case final before?) {
      if (board.find(before.id) != null) _actions.preview(before);
    } else {
      board.remove(s.id);
    }
    if (keep && storeDrawText(s, _actions, board, s.text)) _select(s.id);
    return true;
  }

  /// The chosen picture goes to the middle of the screen, ready to be moved.
  void placeImage() {
    final canvas = _canvas();
    final image = ref.read(drawingProvider).placing?.image;
    if (!state || canvas == null || image == null) return;
    final (board, size) = canvas;
    _actions.placeImage(pictureCorners(image, const ui.Offset(0.5, 0.5), size));
    _mouse(false);
    _capture();
    _select(board.strokes.lastOrNull?.id);
  }

  void remove(DrawStroke s) {
    _actions.remove(s);
    _select(null);
  }

  void _release() {
    _pen.finish();
    _drag = null;
    _points?.cancel();
    _points = null;
    _overlay.penStop();
  }

  void stop() {
    if (!state) return;
    _endText();
    state = false;
    _release();
    _select(null);
    ref.read(appWindowsProvider.notifier).close(const PanelWindowTarget(PanelKind.pen));
  }
}

final screenPenProvider = NotifierProvider<ScreenPen, bool>(ScreenPen.new);
