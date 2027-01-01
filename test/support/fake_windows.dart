import 'dart:ui' show FlutterView, Scene;

import 'package:flutter_test/flutter_test.dart';
import 'package:koksha/core/desktop/desktop.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:material_ui/material_ui.dart';

/// One more Flutter view next to the test one: the content is in the tree but
/// is not drawn.
class _FakeView extends TestFlutterView {
  _FakeView(FlutterView view, this.viewId)
    : super(
        view: view,
        platformDispatcher: view.platformDispatcher as TestPlatformDispatcher,
        display: view.display as TestDisplay,
      );

  @override
  final int viewId;

  @override
  void render(Scene scene, {Size? size}) {}
}

class FakeWindow extends ChangeNotifier implements NativeWindow {
  FakeWindow(this.options, this._onClosed, this._view);

  final WindowOptions options;
  final void Function() _onClosed;
  final FlutterView? _view;
  String? title;
  bool onTop = false;
  bool closed = false;
  int activations = 0;
  bool _active = false;

  @override
  bool get active => _active;

  void focus(bool on) {
    _active = on;
    notifyListeners();
  }

  @override
  WindowFrame? get frame => null;

  @override
  Future<void> reveal(Color background) async {}

  @override
  void activate() => activations++;

  @override
  void close() {
    if (closed) return;
    closed = true;
    _onClosed();
  }

  @override
  void setTitle(String title) => this.title = title;

  @override
  void setAlwaysOnTop(bool on) => onTop = on;

  Size? size;

  @override
  void fitCorner(Size size) => this.size = size;

  @override
  void startDragging() {}

  @override
  Widget view(Widget child) => View(key: ObjectKey(this), view: _view!, child: child);

  @override
  Widget resizeArea(Widget child) => child;
}

class FakeWindows implements WindowBackend {
  FakeWindows([this._base]);

  /// The test view next to which windows are drawn (needed only with
  /// `AppWindowsHost`).
  final FlutterView? _base;
  final opened = <FakeWindow>[];

  @override
  NativeWindow open(WindowOptions options, void Function() onClosed) {
    final base = _base;
    final w = FakeWindow(options, onClosed, base == null ? null : _FakeView(base, 100 + opened.length));
    opened.add(w);
    return w;
  }
}

/// A frame drawn by the app.
class FakeFrame extends ChangeNotifier implements WindowFrame {
  @override
  bool get main => true;
  @override
  bool get maximized => false;
  @override
  void minimize() {}
  @override
  void toggleMaximize() {}
  @override
  void close() {}
  @override
  Widget dragArea(Widget child) => child;
  @override
  Widget maximizeArea(Widget child) => child;
  @override
  bool overMaximize() => false;
}

/// The shape of the main window without a window.
class FakeShaper implements WindowShaper {
  final sizes = <WindowShape, Size>{};
  final log = <(WindowShape, bool)>[];
  @override
  (WindowShape, Size)? plain;

  @override
  void remember(WindowShape shape, Size size) => sizes[shape] = size;

  @override
  void reshape(WindowShape next, {bool onTop = false}) {
    log.add((next, onTop));
    plain = (next, sizes[next] ?? next.size);
  }
}
