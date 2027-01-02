// What the server said last stays, so that a screen opens whole instead of filling in before the
// eyes.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

extension RememberedRef on Ref {
  /// The answer outlives the screen that asked for it. When a screen opens again, it shows the last
  /// answer at once, and the provider asks anew.
  void remembered() {
    keepAlive();
    onResume(
      // Not at once: a screen is being built.
      () => scheduleMicrotask(() {
        if (mounted) invalidateSelf();
      }),
    );
  }
}

/// How long a window waits for its contents before it opens without them.
const _patience = Duration(milliseconds: 300);

/// Before a window opens: most answers come in this time, and then it opens whole.
Future<void> shortly(Iterable<Future<Object?>> answers) => Future.any([
  Future.wait([for (final a in answers) a.catchError((Object _) => null)]),
  Future<void>.delayed(_patience),
]);
