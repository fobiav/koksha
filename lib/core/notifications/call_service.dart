// A call goes on when the phone is locked or another app is open: Android keeps
// the app alive while its notification of the call is shown.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../calls/calls.dart';
import '../messaging/messaging.dart';
import '../platform.dart';
import 'notifications.dart';

/// What the notification was shown for.
typedef _Shown = ({String roomId, bool mic, bool camera});

class CallService extends Notifier<void> {
  _Shown? _shown;

  @override
  void build() {
    if (!isAndroid) return;
    final system = ref.watch(systemNotificationsProvider);
    ref.listen(activeCallProvider, (_, call) => _update(call), fireImmediately: true);
    ref.listen(appActiveProvider, (_, _) => _update(ref.read(activeCallProvider)));
    ref.onDispose(() {
      if (_shown != null) system.hideCall().ignore();
    });
  }

  void _update(ActiveCall? call) {
    final system = ref.read(systemNotificationsProvider);
    if (call == null) {
      if (_shown != null) system.hideCall().ignore();
      _shown = null;
      return;
    }
    // The microphone and the camera are given to a service only while the app is
    // on the screen, and only after the person allowed them.
    if (call.phase != CallPhase.live || !ref.read(appActiveProvider)) return;
    final me = call.participants.where((p) => p.local).firstOrNull;
    if (me == null) return;
    final was = _shown?.roomId == call.roomId ? _shown : null;
    final next = (
      roomId: call.roomId,
      // Kept once given: a muted microphone may be turned on in the background.
      mic: (was?.mic ?? false) || me.micOn,
      camera: (was?.camera ?? false) || me.cameraOn,
    );
    if (next == _shown) return;
    _shown = next;
    final title = ref.read(clientProvider)?.room(roomId: call.roomId)?.title ?? '';
    system.showCall(title: title, payload: call.roomId, mic: next.mic, camera: next.camera).ignore();
  }
}

final callServiceProvider = NotifierProvider<CallService, void>(CallService.new);
