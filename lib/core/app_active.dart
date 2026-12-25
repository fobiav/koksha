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
    final focused = ref.watch(windowFocusProvider);
    if (focused != null) {
      // Not from the state of the app: it is put together from all its windows. An app started in the
      // tray hears nothing until its window is opened, and once a notification has been shown, it
      // takes the hidden main window for one in front of the person.
      final listener = AppLifecycleListener(onStateChange: (_) => Timer.run(check));
      final asking = Timer.periodic(const Duration(seconds: 1), (_) => check());
      ref.onDispose(() {
        listener.dispose();
        asking.cancel();
      });
      return focused();
    }
    final listener = AppLifecycleListener(onStateChange: (s) => state = s == AppLifecycleState.resumed);
    ref.onDispose(listener.dispose);
    final s = WidgetsBinding.instance.lifecycleState;
    if (s != null) return s == AppLifecycleState.resumed;
    // On a phone the app may run without a window: nothing has told its state.
    return !isAndroid;
  }

  /// The state right now, where the system can be asked about it.
  bool check() {
    if (!ref.mounted) return false;
    if (ref.read(windowFocusProvider) case final focused?) state = focused();
    return state;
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
