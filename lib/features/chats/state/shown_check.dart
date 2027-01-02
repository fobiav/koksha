/// A new message gets to the screen even if nobody touches the window.
library;

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_active.dart';
import '../../../core/log.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/platform.dart';
import '../../../core/windows/native_windows.dart' show mainWindow;
import 'chats_state.dart';

/// How long after a change the open chat is looked at.
const shownCheckAfter = Duration(seconds: 1);

/// On a computer the open chat may stay in sight while the person works in another program. In a
/// window in front everything is read and drawn again with every movement of the mouse, here nothing
/// else would bring a change that has been lost on its way, so it is looked for. What was lost, the
/// reading or the drawing, goes to the log.
final shownCheckProvider = Provider<void>((ref) {
  if (isAndroid) return;
  Timer? timer;
  ref.onDispose(() => timer?.cancel());

  Future<void> check(String roomId, Duration frameBefore) async {
    if (ref.read(appActiveProvider) || ref.read(selectedRoomProvider) != roomId) return;
    if (Platform.isWindows) {
      // In the tray or minimised nothing has to be drawn.
      final window = mainWindow();
      if (window == null || !window.isVisible || window.isMinimized) return;
    }
    final timeline = timelineProvider(roomId);
    final newest = (await ref.read(clientProvider)?.timeline(roomId: roomId))?.items.lastOrNull?.id;
    if (!ref.mounted) return;
    final shown = ref.read(timeline).value;
    final read = newest == null || shown == null || shown.items.lastOrNull?.id == newest;
    final binding = SchedulerBinding.instance;
    final drawn = binding.currentSystemFrameTimeStamp != frameBefore;
    // Also when all is well: then what hides the message comes after the drawing.
    appLog.add(
      'Window',
      'a message in the open chat, not in front: ${read ? 'read' : 'NOT read'}, ${drawn ? 'drawn' : 'NOT drawn'}, '
          '${binding.lifecycleState?.name}, frames ${binding.framesEnabled ? 'on' : 'off'}, '
          '${binding.hasScheduledFrame ? 'one is waited for' : 'none asked for'}, '
          'windows: ${binding.platformDispatcher.views.length}',
    );
    if (!read) await ref.read(timeline.notifier).reload();
    if (!drawn) {
      // Does not wait for the one that never came.
      binding.scheduleWarmUpFrame();
    } else {
      // The same picture once more: the system may have dropped the only one.
      binding.scheduleForcedFrame();
    }
  }

  listenUpdates(ref, (u) => u.kind == UpdateKind.timeline, (u) {
    final id = u.roomId;
    if (id == null || ref.read(appActiveProvider) || ref.read(selectedRoomProvider) != id) return;
    final before = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    timer?.cancel();
    timer = Timer(shownCheckAfter, () => check(id, before).ignore());
  });
});
