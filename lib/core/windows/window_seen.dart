import 'dart:async';

import 'package:flutter/widgets.dart';

import 'native_windows.dart';

/// Tells a state when its window is minimised, hidden or shown again: a video in it is not worth
/// receiving and drawing while nobody can see it. A hidden window is not built anew, so everything
/// has to be done right in [onWindowSeen].
mixin WindowSeen<T extends StatefulWidget> on State<T> {
  /// The system tells about this in different ways for the main window and the separate ones, and
  /// asking costs nothing.
  static const _period = Duration(milliseconds: 250);

  /// Replaced in tests.
  static bool Function(BuildContext context) seenAt = windowSeenAt;

  late final Timer _timer;
  bool _seen = true;

  bool get windowSeen => _seen;

  void onWindowSeen(bool seen);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_period, (_) {
      final now = seenAt(context);
      if (now == _seen) return;
      _seen = now;
      onWindowSeen(now);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
