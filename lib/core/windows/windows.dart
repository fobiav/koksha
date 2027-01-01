// Separate windows: a chat or a stream in its own window. One app for all
// windows: state, client and call are shared, so a chat in a window is not
// loaded twice and video is not decoded twice.
//
// Only `native_windows.dart` knows how a window works in the system; the
// content is in `features/windows`.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../accounts/accounts.dart';
import '../calls/calls.dart';
import '../platform.dart';
import 'native_windows.dart';

/// What a separate window shows.
sealed class WindowTarget {
  const WindowTarget();
}

final class ChatWindowTarget extends WindowTarget {
  const ChatWindowTarget(this.roomId);

  final String roomId;

  @override
  bool operator ==(Object other) => other is ChatWindowTarget && other.roomId == roomId;

  @override
  int get hashCode => Object.hash('chat', roomId);
}

/// A shared screen ([screen]) or the camera of a call participant.
final class StreamWindowTarget extends WindowTarget {
  const StreamWindowTarget(this.identity, {required this.screen});

  final String identity;
  final bool screen;

  @override
  bool operator ==(Object other) => other is StreamWindowTarget && other.identity == identity && other.screen == screen;

  @override
  int get hashCode => Object.hash('stream', identity, screen);
}

/// Size of the drawing panel: all tools fit in it.
const penPanelSize = Size(900, 136);

/// The panel of remote control: a question with its explanation has to fit.
const controlPanelSize = Size(760, 148);

/// The smallest sizes at which everything fits in the window.
const mainWindowMinimum = Size(800, 560);
const _chatWindowMinimum = Size(420, 480);

/// A small panel at the top edge of the screen while I share it.
enum PanelKind {
  /// Who controls my screen.
  control,

  /// Tools for drawing right on the screen.
  pen,
}

final class PanelWindowTarget extends WindowTarget {
  const PanelWindowTarget(this.kind);

  final PanelKind kind;

  @override
  bool operator ==(Object other) => other is PanelWindowTarget && other.kind == kind;

  @override
  int get hashCode => Object.hash('panel', kind);
}

/// Notifications in the corner of the screen.
final class PopupWindowTarget extends WindowTarget {
  const PopupWindowTarget({this.viewers = false});

  /// What those who watch my screen see in that place: the cards with everything hidden. It lies right
  /// under the real window, which is not captured.
  final bool viewers;

  @override
  bool operator ==(Object other) => other is PopupWindowTarget && other.viewers == viewers;

  @override
  int get hashCode => Object.hash('popup', viewers);
}

const popupWidth = 360.0;

/// Where the window appears.
enum WindowPlace {
  /// Wherever the system decides.
  auto,

  /// In the middle of the top edge of the screen.
  top,

  /// In the bottom right corner of the screen.
  corner,
}

/// How to open the window.
class WindowOptions {
  const WindowOptions({
    required this.title,
    required this.size,
    required this.minimum,
    this.frameless = false,
    this.place = WindowPlace.auto,
    this.onTop = false,
    this.hiddenFromShare = false,
    this.passive = false,
    this.clear = false,
  });

  final String title;
  final Size size;
  final Size minimum;

  /// Without a frame and title: the window is dragged by its content (streams).
  final bool frameless;
  final WindowPlace place;

  /// Above all windows at once.
  final bool onTop;

  /// Excluded from screen sharing and screenshots.
  final bool hiddenFromShare;

  /// Never takes the focus, not even when shown or pressed, and is not on the
  /// taskbar.
  final bool passive;

  /// Only what is drawn in the window is seen, with everything behind it (Windows).
  final bool clear;
}

/// A window frame drawn by the app itself (in theme colours). Tells listeners
/// when the window is maximised or restored.
abstract interface class WindowFrame implements Listenable {
  /// The main window, not a separate one.
  bool get main;
  bool get maximized;

  void minimize();
  void toggleMaximize();
  void close();

  /// The place by which the window is dragged (a double click maximises).
  Widget dragArea(Widget child);

  /// The "maximise" button: the system shows window layouts at it.
  Widget maximizeArea(Widget child);

  /// The mouse is over that button.
  bool overMaximize();
}

/// Own frame of the main window; `null` means the system draws it.
final mainWindowFrameProvider = Provider<WindowFrame?>((ref) {
  if (!isWindows || !nativeWindowsEnabled) return null;
  final own = mainWindowFrame();
  if (own != null) ref.onDispose(own.dispose);
  return own?.frame;
});

/// A system window. Tells listeners about changes (focused or not).
abstract interface class NativeWindow implements Listenable {
  /// Focused.
  bool get active;

  /// Own frame; `null` means there is none or the system draws it.
  WindowFrame? get frame;

  /// The content is there: a new window is kept off the screen until it has been drawn. [background]
  /// is seen in it if the system is late with the picture.
  Future<void> reveal(Color background);
  void activate();
  void close();
  void setTitle(String title);
  void setAlwaysOnTop(bool on);

  /// Another size for a window in the corner of the screen: it stays there.
  void fitCorner(Size size);

  /// Start dragging (called while the mouse button is pressed).
  void startDragging();

  /// A widget that draws [child] in this window.
  Widget view(Widget child);

  /// Handles along the edges for resizing a frameless window.
  Widget resizeArea(Widget child);
}

/// Opens system windows (fake ones in tests).
abstract interface class WindowBackend {
  /// [onClosed]: the window was closed (by the button or [NativeWindow.close]).
  NativeWindow open(WindowOptions options, void Function() onClosed);
}

/// `null`: no separate windows (phone, tests without windows).
final windowBackendProvider = Provider<WindowBackend?>(
  (ref) => isDesktop && nativeWindowsEnabled ? const FlutterWindowBackend() : null,
);

/// An open separate window.
class OpenWindow {
  const OpenWindow(this.target, this.window, {required this.title, this.active = false, this.onTop = false});

  final WindowTarget target;
  final NativeWindow window;
  final String title;
  final bool active;
  final bool onTop;

  OpenWindow copyWith({String? title, bool? active, bool? onTop}) =>
      OpenWindow(target, window, title: title ?? this.title, active: active ?? this.active, onTop: onTop ?? this.onTop);
}

/// All separate windows. One window per chat or stream: opening it again brings
/// the open one forward. They close by themselves: chats when the account
/// changes, streams when sharing or the call ends.
class AppWindowsController extends Notifier<List<OpenWindow>> {
  final _native = <NativeWindow>{};

  @override
  List<OpenWindow> build() {
    ref.watch(currentSessionProvider);
    ref.onDispose(() {
      final opened = _native.toList();
      _native.clear();
      for (final w in opened) {
        w.close();
      }
    });
    ref.listen(activeCallProvider, (_, call) {
      for (final o in state.toList()) {
        if (o.target case final StreamWindowTarget t when !_alive(t, call)) close(t);
        if (o.target is PanelWindowTarget && call == null) close(o.target);
      }
    });
    return const [];
  }

  static bool _alive(StreamWindowTarget t, ActiveCall? call) {
    final p = call?.participants.where((p) => p.identity == t.identity).firstOrNull;
    if (p == null) return false;
    return t.screen ? p.screenOn && (p.watching || p.local) : p.cameraOn;
  }

  bool get available => ref.read(windowBackendProvider) != null;

  /// [mini]: a small stream window above the desktop.
  void open(WindowTarget target, String title, {bool mini = false}) {
    final opened = state.where((o) => o.target == target).firstOrNull;
    if (opened != null) return opened.window.activate();
    _open(target, title, mini: mini);
  }

  void _open(WindowTarget target, String title, {bool mini = false, Size size = Size.zero}) {
    final backend = ref.read(windowBackendProvider);
    if (backend == null) return;
    final options = switch (target) {
      ChatWindowTarget() => WindowOptions(title: title, size: const Size(520, 760), minimum: _chatWindowMinimum),
      StreamWindowTarget() => WindowOptions(
        title: title,
        size: mini ? const Size(400, 225) : const Size(960, 540),
        minimum: const Size(240, 135),
        frameless: true,
        place: mini ? WindowPlace.corner : WindowPlace.auto,
        onTop: mini,
      ),
      PanelWindowTarget(:final kind) => WindowOptions(
        title: title,
        size: kind == PanelKind.pen ? penPanelSize : controlPanelSize,
        minimum: const Size(320, 60),
        frameless: true,
        place: WindowPlace.top,
        onTop: true,
        hiddenFromShare: true,
      ),
      PopupWindowTarget(:final viewers) => WindowOptions(
        title: title,
        size: size,
        minimum: const Size(popupWidth, 60),
        frameless: true,
        place: WindowPlace.corner,
        onTop: true,
        hiddenFromShare: !viewers,
        passive: true,
        clear: true,
      ),
    };
    late final NativeWindow window;
    window = backend.open(options, () => _closed(window));
    _native.add(window);
    window.addListener(() => _changed(window));
    state = [...state, OpenWindow(target, window, title: title, active: window.active, onTop: options.onTop)];
  }

  /// Notifications in the corner: opens their window or changes its size.
  void openPopup(Size size, {bool viewers = false}) {
    final target = PopupWindowTarget(viewers: viewers);
    final opened = state.where((o) => o.target == target).firstOrNull;
    opened == null ? _open(target, 'Koksha', size: size) : opened.window.fitCorner(size);
  }

  void close(WindowTarget target) => state.where((o) => o.target == target).firstOrNull?.window.close();

  void setTitle(WindowTarget target, String title) {
    final o = state.where((o) => o.target == target).firstOrNull;
    if (o == null) return;
    o.window.setTitle(title);
    _replace(o.window, (o) => o.copyWith(title: title));
  }

  void setOnTop(WindowTarget target, bool on) {
    final o = state.where((o) => o.target == target).firstOrNull;
    if (o == null || o.onTop == on) return;
    o.window.setAlwaysOnTop(on);
    _replace(o.window, (o) => o.copyWith(onTop: on));
  }

  void _closed(NativeWindow w) {
    // Not from the list: windows of the previous account, nobody shows them any
    // more.
    if (!_native.remove(w)) return;
    state = [
      for (final o in state)
        if (o.window != w) o,
    ];
  }

  /// The system reports a focus change slightly before it happens, so ask once
  /// the event has been handled.
  void _changed(NativeWindow w) => Timer.run(() {
    if (_native.contains(w)) _replace(w, (o) => o.copyWith(active: w.active));
  });

  void _replace(NativeWindow w, OpenWindow Function(OpenWindow) f) {
    final i = state.indexWhere((o) => o.window == w);
    if (i < 0) return;
    final next = f(state[i]);
    final prev = state[i];
    if (next.active == prev.active && next.onTop == prev.onTop && next.title == prev.title) return;
    state = [...state]..[i] = next;
  }
}

final appWindowsProvider = NotifierProvider<AppWindowsController, List<OpenWindow>>(AppWindowsController.new);

/// The focused separate window (`null`: the focus is in the main window or
/// another program).
final activeWindowProvider = Provider<WindowTarget?>(
  (ref) => ref.watch(appWindowsProvider).where((o) => o.active).firstOrNull?.target,
);
