// Participants' drawings over the screen or window I share: for them the
// drawings lie on the stream picture, for me right on the desktop, in a
// transparent window of the core (Windows only so far). The same code draws
// them as the canvas in the app, the core only holds the picture in place.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show BoardPatches, DrawBoard, DrawPen, DrawStroke, DrawTool, drawingAt;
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

class RustScreenOverlay implements ScreenOverlay {
  /// At most 60 times a second (the next frame waits for the previous one).
  static const _frame = Duration(milliseconds: 16);

  /// The window could have been resized: check the size even without new
  /// drawings.
  static const _follow = Duration(milliseconds: 300);

  ScreenSource? _source;
  DrawBoard? _board;
  Timer? _next;
  Timer? _watch;
  bool _busy = false;
  bool _dirty = false;
  BoardPatches? _patches;
  bool _onScreen = false;
  String? _selected;

  @override
  void show(ScreenSource source, DrawBoard board) {
    if (!bridge.overlaySupported() || (source.id == _source?.id && identical(board, _board))) return;
    _detach();
    _source = source;
    _board = board..addListener(_changed);
    _watch = Timer.periodic(_follow, (_) {
      if (_source != null && sizeOf(_source!) != _patches?.size) _changed();
    });
    _changed();
  }

  @override
  void hide() {
    _detach();
    if (bridge.overlaySupported()) bridge.overlayHide();
  }

  @override
  void select(String? id) {
    if (id == _selected) return;
    _selected = id;
    _changed();
  }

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

  void _detach() {
    _board?.removeListener(_changed);
    _board = _source = _patches = _selected = null;
    _onScreen = false;
    _next?.cancel();
    _watch?.cancel();
    _next = _watch = null;
  }

  @override
  ui.Size? sizeOf(ScreenSource source) {
    final area = input.sourceSize(sourceId: source.id, window: source.window);
    return area == null ? null : ui.Size(area.width.toDouble(), area.height.toDouble());
  }

  void _changed() {
    _dirty = true;
    if (!_busy) _next ??= Timer(_frame, _paint);
  }

  /// For the log: why the drawings may be not seen or get into the stream.
  void _report(ScreenSource source, ui.Size size, bool shown) => Timer(const Duration(seconds: 1), () {
    final area = '${size.width.round()}x${size.height.round()}';
    appLog.add(
      'Overlay',
      '${source.window ? 'window' : 'screen'} ${source.id}, $area, '
          '${shown ? 'shown' : 'failed'}, ${bridge.overlayExcluded() ? 'kept out of the stream' : 'gets into the stream'}',
    );
  });

  Future<void> _paint() async {
    _next = null;
    final board = _board;
    final source = _source;
    final size = source == null ? null : sizeOf(source);
    if (board == null || source == null || size == null) return;
    if (_patches?.board != board || _patches?.size != size) {
      _patches = BoardPatches(board, size);
      if (_onScreen) bridge.overlayHide();
      _onScreen = false;
    }
    final patches = _patches!;
    _busy = true;
    _dirty = false;
    try {
      board.dropFaded();
      final part = await patches.next(selected: _selected == null ? null : board.find(_selected!));
      if (part == null || !identical(patches, _patches)) return;
      final (image, at) = part;
      final data = await image.toByteData();
      if (data != null && identical(patches, _patches)) {
        final ok = bridge.overlayShow(
          sourceId: source.id,
          window: source.window,
          change: bridge.OverlayPart(
            canvasWidth: size.width.round(),
            canvasHeight: size.height.round(),
            x: at.dx.round(),
            y: at.dy.round(),
            width: image.width,
            height: image.height,
            rgba: data.buffer.asUint8List(),
            empty: patches.empty,
          ),
        );
        if (!_onScreen) _report(source, size, ok);
        _onScreen = true;
      }
      image.dispose();
    } finally {
      _busy = false;
      // The pointer trail fades even without new points.
      if (identical(board, _board) && (_dirty || board.fading)) _next ??= Timer(_frame, _paint);
    }
  }
}

final screenOverlayProvider = Provider<ScreenOverlay>((ref) => RustScreenOverlay());

/// Follows the stream and its drawings; lives as long as the app runs.
final screenDrawingsProvider = Provider<void>((ref) {
  final overlay = ref.watch(screenOverlayProvider);
  var shown = false;
  void update() {
    final call = ref.read(activeCallProvider);
    final source = ref.read(activeCallProvider.notifier).sharedSource;
    final me = call?.participants.where((p) => p.local).firstOrNull?.identity;
    if (me == null || source == null) {
      if (shown) overlay.hide();
      shown = false;
      return;
    }
    shown = true;
    overlay.show(source, ref.read(drawingProvider.notifier).board(screenBoard(me)));
  }

  ref.listen(
    activeCallProvider.select((c) => (c?.call.callId, c?.screenOn, c?.sharing, c?.sharedId)),
    (_, _) => update(),
  );
  ref.listen(drawingProvider.select((d) => d.used), (_, _) => update());
  ref.listen(screenSelectionProvider, (_, id) => overlay.select(id));
  ref.onDispose(() {
    if (shown) overlay.hide();
  });
});

/// The drawing selected right on the screen.
class ScreenSelection extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

final screenSelectionProvider = NotifierProvider<ScreenSelection, String?>(ScreenSelection.new);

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

  /// The drawing being moved and where it was taken.
  (DrawStroke, ui.Offset)? _drag;

  ScreenOverlay get _overlay => ref.read(screenOverlayProvider);

  /// These tools need the keyboard or a picker, so they are not offered on the
  /// screen.
  static const _notHere = {DrawTool.text, DrawTool.image};

  static bool offers(DrawTool t) => !_notHere.contains(t);

  @override
  bool build() {
    ref.listen(activeCallProvider.select((c) => c?.screenOn ?? false), (_, sharing) => _watch(sharing));
    // Another window: the pen was over the old one.
    ref.listen(activeCallProvider.select((c) => c?.sharedId), (_, _) => stop());
    // A tool was chosen: the mouse draws again.
    ref.listen(drawingProvider.select((d) => d.brush.tool), (_, tool) {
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
    final actions = BoardActions(drawing, board, onPaste: nothing, onUndo: (_) {}, onImageError: nothing);
    final tool = ref.read(drawingProvider).brush.tool;
    if (_notHere.contains(tool) || tool == DrawTool.move) drawing.setTool(DrawTool.pen);
    _pen = DrawPen(actions: () => actions, brush: () => ref.read(drawingProvider).brush);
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
    if (ref.read(screenMouseProvider)) return _release();
    _points ??= _overlay
        .pen(source)
        .listen(
          (p) => switch (p.kind) {
            _ when ref.read(drawingProvider).brush.tool == DrawTool.move => _move(p),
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

  /// Take a drawing right on the screen and move it.
  void _move(OverlayPoint p) {
    final source = ref.read(activeCallProvider.notifier).sharedSource;
    final size = source == null ? null : _overlay.sizeOf(source);
    if (size == null) return;
    final drawing = ref.read(drawingProvider.notifier);
    final name = screenBoard(drawing.me);
    final board = drawing.board(name);
    switch (p.kind) {
      case OverlayPointKind.down:
        final hit = drawingAt(board, ui.Offset(p.at.dx * size.width, p.at.dy * size.height), size);
        _drag = hit == null || hit.locked ? null : (hit, p.at);
        _select(hit?.id);
      case OverlayPointKind.move:
        if (_drag case (final s, final from)) {
          drawing.preview(name, s.copyWith(points: [for (final o in s.points) o + p.at - from]));
        }
      case OverlayPointKind.up:
        final from = _drag?.$1;
        _drag = null;
        final now = from == null ? null : board.find(from.id);
        if (from != null && now != null && now.points.first != from.points.first) drawing.change(name, from, now);
    }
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
    state = false;
    _release();
    _select(null);
    ref.read(appWindowsProvider.notifier).close(const PanelWindowTarget(PanelKind.pen));
  }
}

final screenPenProvider = NotifierProvider<ScreenPen, bool>(ScreenPen.new);
