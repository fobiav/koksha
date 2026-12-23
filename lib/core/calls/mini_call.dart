// The call in a small always-on-top window: the main window shrinks to a corner
// and stays above other programs with only the call inside. Streams in separate
// windows are in `core/windows`.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../desktop/desktop.dart';
import 'calls.dart';

/// Shrink the window or restore it (`null` outside computers).
final miniWindowProvider = Provider<void Function(bool on)?>((ref) => ref.watch(desktopShellProvider)?.setMini);

class MiniCallController extends Notifier<bool> {
  @override
  bool build() {
    // The call ended: the window returns by itself.
    ref.listen(activeCallProvider, (_, next) {
      if (next == null && state) set(false);
    });
    return false;
  }

  bool get available => ref.read(miniWindowProvider) != null;

  void set(bool on) {
    final apply = ref.read(miniWindowProvider);
    if (apply == null || on == state) return;
    if (on && ref.read(activeCallProvider) == null) return;
    apply(on);
    state = on;
  }
}

final miniCallProvider = NotifierProvider<MiniCallController, bool>(MiniCallController.new);
