// Whether the person sees the app: the state of its window.

import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'platform.dart';

/// The app window is in front (focused and not minimised).
class AppActive extends Notifier<bool> {
  @override
  bool build() {
    final listener = AppLifecycleListener(onStateChange: (s) => state = s == AppLifecycleState.resumed);
    ref.onDispose(listener.dispose);
    final s = WidgetsBinding.instance.lifecycleState;
    // On a phone the app may run without a window: nothing has told its state.
    return s == null ? !isAndroid : s == AppLifecycleState.resumed;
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
