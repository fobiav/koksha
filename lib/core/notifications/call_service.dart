// A call goes on when the phone is locked or another app is open: Android keeps
// the app alive while its notification of the call is shown.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../calls/calls.dart';
import '../calls/phone_call.dart';
import '../messaging/messaging.dart';
import '../platform.dart';
import 'notifications.dart';

/// What the notification was shown for.
typedef _Shown = ({String roomId, bool mic, bool camera, bool screen});

class CallService extends Notifier<void> {
  _Shown? _shown;

  /// The person has just allowed to share the screen, see [prepareScreen].
  bool _screenSoon = false;

  @override
  void build() {
    if (!isAndroid) return;
    final system = ref.watch(systemNotificationsProvider);
    ref.listen(activeCallProvider, (_, call) => _update(call), fireImmediately: true);
    ref.listen(appActiveProvider, (_, _) => _update(ref.read(activeCallProvider)));
    ref.onDispose(() {
      if (_shown != null) _end(system);
    });
  }

  void _update(ActiveCall? call) {
    final system = ref.read(systemNotificationsProvider);
    if (call == null) {
      if (_shown != null) _end(system);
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
      screen: _screenSoon || call.sharing,
    );
    if (call.sharing) _screenSoon = false;
    if (next == _shown) return;
    if (_shown == null) PhoneCall.awake(on: true).ignore();
    _shown = next;
    final title = ref.read(clientProvider)?.room(roomId: call.roomId)?.title ?? '';
    system
        .showCall(title: title, payload: call.roomId, mic: next.mic, camera: next.camera, screen: next.screen)
        .ignore();
  }

  static void _end(SystemNotifications system) {
    system.hideCall().ignore();
    PhoneCall.awake(on: false).ignore();
  }

  /// Android gives the screen only to an app whose notification already says
  /// so, and lets it say so only after the person has agreed.
  Future<void> prepareScreen() async {
    // The question of the system has just closed: the app is about to return.
    for (var i = 0; i < 20 && !ref.read(appActiveProvider); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    _screenSoon = true;
    _update(ref.read(activeCallProvider));
    // The service starts a moment later, and nothing tells when.
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  /// The sharing could not begin.
  void screenFailed() {
    _screenSoon = false;
    _update(ref.read(activeCallProvider));
  }
}

final callServiceProvider = NotifierProvider<CallService, void>(CallService.new);
