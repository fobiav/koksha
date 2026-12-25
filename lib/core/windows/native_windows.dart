// System windows through Flutter multi-window support. It is still experimental
// and may change with a new Flutter version, so only this file imports its
// internals (the Flutter version is pinned in CI).

// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';

import 'package:flutter/src/foundation/_features.dart' as features;
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:flutter/widgets.dart';
import 'package:nativeapi/nativeapi.dart' as na show DisplayManager;
import 'package:window_manager/window_manager.dart' as wm;
import 'package:window_manager/windowing.dart';

import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/app.dart' show mouseOverMaximizeButton, systemWindowShadow;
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
      // Not right now, as with the title bar of the main window: the window is opened from a press,
      // and changing its frame before it has drawn anything may leave it never shown.
      Timer.run(() {
        if (!controller.isDestroyed) _apply(native, options);
      });
      Timer(_shownIn, () {
        if (controller.isDestroyed || native.isVisible) return;
        appLog.add('Windows', 'a separate window was not shown by itself');
        native.show();
      });
    }
    return _FlutterWindow(controller, options.frameless || native == null || !isWindows ? null : _Frame(native));
  }
}

void _apply(wm.Window w, WindowOptions options) {
  if (options.passive) {
    w.isNonActivating = true;
    w.isVisibleInTaskbar = false;
  }
  if (options.frameless) {
    w.setFrameless(true);
    if (isWindows && !options.passive) _contentOnly(w);
  }
  if (options.hiddenFromShare) w.setContentProtection(true);
  final place = options.place;
  if (place != WindowPlace.auto) {
    final area = na.DisplayManager.instance.getPrimary()?.workArea.toRect();
    if (area != null) {
      final size = options.size;
      if (place == WindowPlace.corner) {
        _toCorner(w, size);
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

void _toCorner(wm.Window w, Size size) {
  final area = na.DisplayManager.instance.getPrimary()?.workArea.toRect();
  if (area == null) return;
  w.bounds = (Offset(area.right - size.width - 20, area.bottom - size.height - 20) & size).toNative();
}

class _Delegate with fw.WindowControllerDelegate {
  _Delegate(this.onClosed);

  final void Function() onClosed;

  @override
  void onWindowDestroyed() => onClosed();
}

class _FlutterWindow implements NativeWindow {
  _FlutterWindow(this._c, this.frame);

  final fw.WindowController _c;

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
    _c.destroy();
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
    if (w != null) _toCorner(w, size);
  }

  @override
  void startDragging() => nativeWindowOf(_c)?.startDragging();

  @override
  Widget view(Widget child) => fw.Window(key: ObjectKey(_c), controller: _c, child: child);

  @override
  Widget resizeArea(Widget child) => wm.DragToResizeArea(window: nativeWindowOf(_c), child: child);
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

/// The content takes the whole window, the shadow stays the system one. Windows 10 otherwise draws
/// a gray line around a window, only on three sides when there is no system title bar.
void _contentOnly(wm.Window w) => systemWindowShadow(window: w.nativeObject.address);

class _Frame extends ChangeNotifier with WidgetsBindingObserver implements WindowFrame {
  _Frame(this._window, {this.main = false}) {
    // Not right now: the frame is created during drawing, and the system
    // repaints the window at once in response; a frame within a frame breaks
    // the screen.
    Timer.run(() {
      if (_disposed) return;
      _window.titleBarStyle = wm.TitleBarStyle.hidden;
      if (isWindows10) _contentOnly(_window);
    });
    // Not a listener of the window: see close_button.dart.
    WidgetsBinding.instance.addObserver(this);
  }

  final wm.Window _window;
  bool _wasMaximized = false;
  bool _wasFull = false;
  bool _disposed = false;

  @override
  final bool main;

  @override
  bool get maximized => !_disposed && _window.isMaximized;

  /// Maximizing and restoring change the size.
  @override
  void didChangeMetrics() {
    if (_disposed) return;
    final full = _window.isFullScreen;
    // Leaving the full screen, the window gets its frame anew.
    if (_wasFull && !full && isWindows10) _contentOnly(_window);
    _wasFull = full;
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
  Widget dragArea(Widget child) => wm.DragToMoveArea(window: _window, child: child);

  @override
  Widget maximizeArea(Widget child) => wm.MaximizeButtonArea(window: _window, child: child);

  @override
  bool overMaximize() => mouseOverMaximizeButton();

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
