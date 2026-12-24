// A stream, a camera or the shared board in full screen: the main window is
// maximised with only that inside.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../desktop/desktop.dart';
import '../windows/windows.dart' show StreamWindowTarget;
import 'calls.dart';

/// The shared board of the call as a full-screen target.
const boardTarget = StreamWindowTarget(sharedBoard, screen: false);

class FullscreenStream extends Notifier<StreamWindowTarget?> {
  @override
  StreamWindowTarget? build() {
    // The stream, camera or call ended: the window returns by itself.
    ref.listen(activeCallProvider, (_, call) {
      final target = state;
      if (target == null) return;
      if (target == boardTarget) {
        if (call == null) set(null);
        return;
      }
      final p = call?.participants.where((p) => p.identity == target.identity).firstOrNull;
      if (p == null || !(target.screen ? p.screenOn && (p.watching || p.local) : p.cameraOn)) set(null);
    });
    ref.listen(drawingProvider.select((d) => d.boardVisible), (_, visible) {
      if (!visible && state == boardTarget) set(null);
    });
    return null;
  }

  void set(StreamWindowTarget? target) {
    if (target == state) return;
    ref.read(desktopShellProvider)?.setFullScreen(target != null);
    state = target;
  }
}

final fullscreenStreamProvider = NotifierProvider<FullscreenStream, StreamWindowTarget?>(FullscreenStream.new);
