// Whether the person sees the app: the state of its window.

import 'dart:async' show Timer;
import 'dart:io' show Platform;

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'platform.dart';
import 'windows/native_windows.dart' show mainWindow;

/// Windows: asks the system whether the main window is in front. A hidden window can have the focus
/// too: one that is opened in the tray gets it like any other. `null`: there is nobody to ask.
final windowFocusProvider = Provider<bool Function()?>(
  (_) => Platform.isWindows
      ? () => switch (mainWindow()) {
          final window? => window.isVisible && window.isFocused,
          null => false,
        }
      : null,
);

/// The app window is in front (focused and not minimised).
class AppActive extends Notifier<bool> {
  @override
  bool build() {
    Timer? asking;
    final listener = AppLifecycleListener(
      onStateChange: (s) {
        asking?.cancel();
        state = s == AppLifecycleState.resumed;
      },
    );
    ref.onDispose(() {
      listener.dispose();
      asking?.cancel();
    });
    final s = WidgetsBinding.instance.lifecycleState;
    if (s != null) return s == AppLifecycleState.resumed;
    // On Windows the state is told only when it changes: an app started in the tray hears nothing
    // until its window is opened, and would take itself for one in front of the person.
    final focused = ref.watch(windowFocusProvider);
    if (focused != null) {
      asking = Timer.periodic(const Duration(seconds: 1), (_) => state = focused());
      return focused();
    }
    // On a phone the app may run without a window: nothing has told its state.
    return !isAndroid;
  }

  void set(bool v) => state = v;
}

final appActiveProvider = NotifierProvider<AppActive, bool>(AppActive.new);

/// Phone: the app is on the screen, even if a system window or the curtain of
/// notifications covers it. Always `true` on a computer.
class AppOnScreen extends Notifier<bool> {
  @override
  bool build() {
    if (!isAndroid) return true;
    final listener = AppLifecycleListener(onStateChange: (s) => state = _seen(s));
    ref.onDispose(listener.dispose);
    return _seen(WidgetsBinding.instance.lifecycleState);
  }

  static bool _seen(AppLifecycleState? s) => s == AppLifecycleState.resumed || s == AppLifecycleState.inactive;

  void set(bool v) => state = v;
}

final appOnScreenProvider = NotifierProvider<AppOnScreen, bool>(AppOnScreen.new);
