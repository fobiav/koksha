// System windows through Flutter multi-window support. It is still experimental
// and may change with a new Flutter version, so only this file imports its
// internals (the Flutter version is pinned in CI).

// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/src/foundation/_features.dart' as features;
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:flutter/widgets.dart';
import 'package:nativeapi/nativeapi.dart' as na show DisplayManager;
import 'package:window_manager/window_manager.dart' as wm;
import 'package:window_manager/windowing.dart';

import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/app.dart'
    show clearWindow, cloakWindow, mouseOverMaximizeButton, ownWindowFrame, windowTitleArea;
import 'windows.dart';

/// Turns separate windows on. Called as the first line of `main` on a computer,
/// before Flutter starts.
void enableNativeWindows() => features.isWindowingEnabled = true;

bool get nativeWindowsEnabled => features.isWindowingEnabled;

/// A new window appears by itself with its first frame; if it has not by now, it is shown anyway.
const _shownIn = Duration(milliseconds: 700);

class FlutterWindowBackend implements WindowBackend {
  const FlutterWindowBackend();

  @override
  NativeWindow open(WindowOptions options, void Function() onClosed) {
    final controller = fw.WindowController(
      size: options.size,
      constraints: BoxConstraints(minWidth: options.minimum.width, minHeight: options.minimum.height),
      title: options.title,
      delegate: _Delegate(onClosed),
    );
    final native = nativeWindowOf(controller);
    if (native != null) {
      // The engine shows a new window with the next frame of any window, before this one has a
      // picture of its own: a white box. The clear one is not white, it is shown as it is.
      if (isWindows && !options.clear) cloakWindow(window: _handle(native), on_: true);
      // Not right now, as with the title bar of the main window: the window is opened from a press,
      // and changing its frame before it has drawn anything may leave it never shown.
      Timer.run(() {
        if (!controller.isDestroyed) _apply(native, options);
      });
      Timer(_shownIn, () {
        if (controller.isDestroyed) return;
        if (isWindows) cloakWindow(window: _handle(native), on_: false);
        if (native.isVisible) return;
        appLog.add('Windows', 'a separate window was not shown by itself');
        native.show();
      });
    }
    return _FlutterWindow(
      controller,
      options.frameless || native == null || !isWindows ? null : _Frame(native),
      edge: options.clear ? 0 : 20,
    );
  }
}

void _apply(wm.Window w, WindowOptions options) {
  if (options.passive) {
    w.isNonActivating = true;
    w.isVisibleInTaskbar = false;
  }
  if (options.frameless) {
    w.setFrameless(true);
    if (isWindows && !options.passive) ownWindowFrame(window: _handle(w), whole: true);
  }
  // The shadow of the window itself is seen through it as a dark box.
  if (options.clear && isWindows) w.hasShadow = false;
  if (options.hiddenFromShare) w.setContentProtection(true);
  // The last word on the frame: the library puts its own back.
  if (options.clear && isWindows) clearWindow(window: _handle(w));
  final place = options.place;
  if (place != WindowPlace.auto) {
    final area = na.DisplayManager.instance.getPrimary()?.workArea.toRect();
    if (area != null) {
      final size = options.size;
      if (place == WindowPlace.corner) {
        _toCorner(w, size, edge: options.clear ? 0 : 20);
      } else {
        w.bounds = (Offset(area.center.dx - size.width / 2, area.top + 8) & size).toNative();
      }
    }
  }
  if (options.onTop) w.isAlwaysOnTop = true;
  // Not with the first frame: while the main window is in the tray, no frames
  // are drawn until some window is seen.
  if (options.passive) w.showInactive();
}

void _toCorner(wm.Window w, Size size, {required double edge}) {
  final area = na.DisplayManager.instance.getPrimary()?.workArea.toRect();
  if (area == null) return;
  w.bounds = (Offset(area.right - size.width - edge, area.bottom - size.height - edge) & size).toNative();
}

class _Delegate with fw.WindowControllerDelegate {
  _Delegate(this.onClosed);

  final void Function() onClosed;

  @override
  void onWindowDestroyed() => onClosed();
}

class _FlutterWindow implements NativeWindow {
  _FlutterWindow(this._c, this.frame, {required this.edge});

  final fw.WindowController _c;

  /// Between the window in the corner and the edges of the screen.
  final double edge;

  @override
  final _Frame? frame;

  @override
  void addListener(VoidCallback listener) => _c.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _c.removeListener(listener);

  @override
  bool get active => !_c.isDestroyed && _c.isActivated;

  @override
  void activate() {
    if (_c.isDestroyed) return;
    if (_c.isMinimized) _c.setMinimized(false);
    nativeWindowOf(_c)?.focus();
  }

  @override
  void close() {
    frame?.dispose();
    // How a window closes is not shown: without its content it is a white box.
    _cloak(true);
    _c.destroy();
  }

  void _cloak(bool on) {
    final w = _c.isDestroyed || !isWindows ? null : nativeWindowOf(_c);
    if (w != null) cloakWindow(window: _handle(w), on_: on);
  }

  @override
  void setTitle(String title) {
    if (!_c.isDestroyed) _c.setTitle(title);
  }

  @override
  void setAlwaysOnTop(bool on) => nativeWindowOf(_c)?.isAlwaysOnTop = on;

  @override
  void fitCorner(Size size) {
    final w = _c.isDestroyed ? null : nativeWindowOf(_c);
    if (w != null) _toCorner(w, size, edge: edge);
  }

  @override
  void startDragging() => nativeWindowOf(_c)?.startDragging();

  @override
  Widget view(Widget child) => fw.Window(
    key: ObjectKey(_c),
    controller: _c,
    child: isWindows ? _Drawn(onDrawn: () => _cloak(false), child: child) : child,
  );

  @override
  Widget resizeArea(Widget child) => isWindows ? child : wm.DragToResizeArea(window: nativeWindowOf(_c), child: child);
}

/// Says when the first picture with [child] is on the screen.
class _Drawn extends StatefulWidget {
  const _Drawn({required this.onDrawn, required this.child});

  final VoidCallback onDrawn;
  final Widget child;

  @override
  State<_Drawn> createState() => _DrawnState();
}

class _DrawnState extends State<_Drawn> {
  /// The engine keeps two frames at most waiting to be drawn, so the third one begins only when the
  /// first is ready.
  static const _frames = 3;

  @override
  void initState() {
    super.initState();
    unawaited(_wait());
  }

  Future<void> _wait() async {
    for (var i = 0; i < _frames; i++) {
      await SchedulerBinding.instance.endOfFrame;
    }
    if (mounted) widget.onDrawn();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

wm.Window? _main;

/// The main window; asked for the first time while there are no others.
wm.Window? mainWindow() => _main ??= wm.WindowManager.instance.getCurrent();

/// The system window in which [context] is drawn.
wm.Window? nativeWindowAt(BuildContext context) {
  final controller = nativeWindowsEnabled ? fw.WindowScope.maybeOf(context) : null;
  return controller is fw.WindowController ? nativeWindowOf(controller) : _main;
}

/// Whether anything of the window with [context] can be on the screen: not minimised and not in the
/// tray. `true` when it is not known.
bool windowSeenAt(BuildContext context) {
  final window = isDesktop ? nativeWindowAt(context) : null;
  return window == null || (window.isVisible && !window.isMinimized);
}

/// Removes the system title bar of the main window.
({WindowFrame frame, void Function() dispose})? mainWindowFrame() {
  final window = mainWindow();
  if (window == null) return null;
  final frame = _Frame(window, main: true);
  return (frame: frame, dispose: frame.dispose);
}

int _handle(wm.Window w) => w.nativeObject.address;

class _Frame extends ChangeNotifier with WidgetsBindingObserver implements WindowFrame {
  _Frame(this._window, {this.main = false}) {
    // Not right now: the frame is created during drawing, and the system
    // repaints the window at once in response; a frame within a frame breaks
    // the screen.
    Timer.run(() {
      if (_disposed) return;
      _window.titleBarStyle = wm.TitleBarStyle.hidden;
      ownWindowFrame(window: _handle(_window), whole: false);
      _owned.value = true;
    });
    // Not a listener of the window: see close_button.dart.
    WidgetsBinding.instance.addObserver(this);
  }

  final wm.Window _window;
  bool _wasMaximized = false;

  /// The system can be told where the title bar is.
  final _owned = ValueNotifier(false);
  bool _disposed = false;

  @override
  final bool main;

  @override
  bool get maximized => !_disposed && _window.isMaximized;

  /// Maximizing and restoring change the size.
  @override
  void didChangeMetrics() {
    if (_disposed) return;
    final now = maximized;
    if (now == _wasMaximized) return;
    _wasMaximized = now;
    notifyListeners();
  }

  @override
  void minimize() => _window.minimize();

  @override
  void toggleMaximize() => _window.isMaximized ? _window.unmaximize() : _window.maximize();

  @override
  void close() => _window.close();

  @override
  Widget dragArea(Widget child) => ValueListenableBuilder(
    valueListenable: _owned,
    builder: (_, owned, child) => _TitleArea(window: owned ? _window : null, child: child),
    child: child,
  );

  @override
  Widget maximizeArea(Widget child) => wm.MaximizeButtonArea(window: _window, child: child);

  @override
  bool overMaximize() => mouseOverMaximizeButton();

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _owned.dispose();
    super.dispose();
  }
}

/// A part of the title bar. The system knows where it is and does everything that belongs to a title
/// bar by itself: moves the window, maximises it by a double click, shows its menu. The content only
/// hears of a press.
class _TitleArea extends SingleChildRenderObjectWidget {
  const _TitleArea({required this.window, super.child});

  /// `null`: not ready yet.
  final wm.Window? window;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTitleArea(window, MediaQuery.devicePixelRatioOf(context));

  @override
  void updateRenderObject(BuildContext context, _RenderTitleArea renderObject) => renderObject
    ..window = window
    ..ratio = MediaQuery.devicePixelRatioOf(context);
}

class _RenderTitleArea extends RenderProxyBoxWithHitTestBehavior {
  _RenderTitleArea(this._window, this._ratio) : super(behavior: HitTestBehavior.opaque);

  wm.Window? _window;
  double _ratio;
  (wm.Window, Rect)? _told;
  bool _scheduled = false;

  set window(wm.Window? value) {
    if (value == _window) return;
    _forget();
    _window = value;
    markNeedsPaint();
  }

  set ratio(double value) {
    if (value == _ratio) return;
    _ratio = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    if (_scheduled) return;
    _scheduled = true;
    // Places are final once everything is painted.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      final window = _window;
      if (!attached || window == null) return;
      final place = localToGlobal(Offset.zero) & size;
      final area = Rect.fromLTRB(place.left * _ratio, place.top * _ratio, place.right * _ratio, place.bottom * _ratio);
      if (_told == (window, area)) return;
      _told = (window, area);
      windowTitleArea(
        window: _handle(window),
        key: identityHashCode(this),
        area: Int32List.fromList([area.left.round(), area.top.round(), area.right.round(), area.bottom.round()]),
      );
    });
  }

  void _forget() {
    if (_told case (final window, _)) windowTitleArea(window: _handle(window), key: identityHashCode(this));
    _told = null;
  }

  @override
  void detach() {
    _forget();
    super.detach();
  }
}
