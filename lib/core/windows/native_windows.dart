// System windows through Flutter multi-window support. It is still experimental
// and may change with a new Flutter version, so only this file imports its
// internals (the Flutter version is pinned in CI).

// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';

import 'package:flutter/src/foundation/_features.dart' as features;
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:flutter/widgets.dart';
import 'package:nativeapi/nativeapi.dart' as na show DisplayManager, Point, WindowShadow;
import 'package:window_manager/window_manager.dart' as wm;
import 'package:window_manager/windowing.dart';

import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/app.dart' show mouseOverMaximizeButton;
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
  if (options.frameless) w.setFrameless(true);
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

/// The system window in which [context] is drawn.
wm.Window? nativeWindowAt(BuildContext context) {
  final controller = nativeWindowsEnabled ? fw.WindowScope.maybeOf(context) : null;
  return controller is fw.WindowController ? nativeWindowOf(controller) : _main;
}

/// Removes the system title bar of the main window.
({WindowFrame frame, void Function() dispose})? mainWindowFrame() {
  final window = wm.WindowManager.instance.getCurrent();
  if (window == null) return null;
  _main = window;
  final frame = _Frame(window, main: true);
  return (frame: frame, dispose: frame.dispose);
}

class _Frame extends ChangeNotifier with WidgetsBindingObserver implements WindowFrame {
  _Frame(this._window, {this.main = false}) {
    // Not right now: the frame is created during drawing, and the system
    // repaints the window at once in response; a frame within a frame breaks
    // the screen.
    Timer.run(() {
      if (_disposed) return;
      _window.titleBarStyle = wm.TitleBarStyle.hidden;
      if (isWindows10) _ownShadow();
    });
    // Not a listener of the window: see close_button.dart.
    WidgetsBinding.instance.addObserver(this);
  }

  final wm.Window _window;
  bool _wasMaximized = false;
  bool _disposed = false;

  /// Windows 10 draws a gray line around a window together with its shadow, and
  /// only on three sides when there is no system title bar. A shadow of our own
  /// takes the place of both.
  void _ownShadow() {
    final shadow = na.WindowShadow.create();
    if (shadow == null) return;
    shadow
      ..setBlurRadius(14)
      ..setOffset(const na.Point(x: 0, y: 3));
    if (_window.setCustomShadow(shadow)) _shadowed = true;
    shadow.dispose();
  }

  bool _shadowed = false;

  @override
  final bool main;

  @override
  bool get maximized => !_disposed && _window.isMaximized;

  /// Maximizing and restoring change the size.
  @override
  void didChangeMetrics() {
    if (_disposed) return;
    if (_shadowed) {
      // It would lie on the neighbouring screen.
      final needed = !_window.isMaximized && !_window.isFullScreen;
      if (_window.hasShadow != needed) _window.hasShadow = needed;
    }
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
