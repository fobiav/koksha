// Notifications about new messages: the core sends `UpdateKind.message`, here
// it is decided whether to show it and what a press does.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;

import '../../l10n/l10n.dart';
import '../calls/calls.dart';
import '../desktop/desktop.dart';
import '../language.dart';
import '../messaging/messaging.dart';
import '../messaging/secret.dart';
import '../platform.dart';
import '../rust/bridge/api/app.dart' show flashWindow;
import '../settings/setting.dart';
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import '../sound/sounds.dart';
import '../windows/windows.dart';
import 'avatar_file.dart';
import 'notices.dart';
import 'system_notifications.dart';

export 'avatar_file.dart';
export 'notices.dart';
export 'system_notifications.dart';

/// Start of the `payload` of a secret chat notification (followed by the chat
/// id).
const secretPayload = 'secret:';

final systemNotificationsProvider = Provider<SystemNotifications>(
  (ref) => LocalSystemNotifications(() => ref.read(l10nProvider)),
);

/// The app window is in front (focused and not minimised).
class AppActive extends Notifier<bool> {
  @override
  bool build() {
    final listener = AppLifecycleListener(onStateChange: (s) => state = s == AppLifecycleState.resumed);
    ref.onDispose(listener.dispose);
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  }

  void set(bool v) => state = v;
}

final appActiveProvider = NotifierProvider<AppActive, bool>(AppActive.new);

/// The chat the person sees now: the one open in the focused window.
final roomOnScreenProvider = Provider<String?>((ref) {
  return switch (ref.watch(activeWindowProvider)) {
    ChatWindowTarget(:final roomId) => roomId,
    StreamWindowTarget() || PanelWindowTarget() || PopupWindowTarget() => null,
    null => ref.watch(appActiveProvider) ? ref.watch(selectedRoomProvider) : null,
  };
});

/// The main window is focused (not a separate window or another program).
final mainWindowActiveProvider = Provider<bool>(
  (ref) => ref.watch(activeWindowProvider) == null && ref.watch(appActiveProvider),
);

/// What a press on a notification does besides opening the chat (the desktop
/// app shows its window).
final onNotificationTapProvider = Provider<void Function()>(
  (ref) =>
      () => ref.read(desktopShellProvider)?.show(),
);

/// Whether a message from a room of [kind] should disturb in [mode]. Muted
/// chats and "Do not disturb" are filtered by the core.
bool shouldNotify({
  required NotifyMode mode,
  required RoomKind? kind,
  required String? roomOnScreen,
  required String roomId,
}) => switch (mode) {
  _ when roomOnScreen == roomId => false,
  NotifyMode.all => true,
  NotifyMode.personal => kind == null || kind == RoomKind.dm,
  NotifyMode.off => false,
};

/// Flash the taskbar button (replaced in tests).
final flashWindowProvider = Provider<void Function()>(
  (ref) => () {
    if (isWindows) flashWindow();
  },
);

/// Open the chat of a notification or card.
void openNotified(Ref ref, String payload) {
  if (payload.startsWith(secretPayload)) {
    ref.read(selectedSecretProvider.notifier).select(payload.substring(secretPayload.length));
  } else {
    ref.read(selectedRoomProvider.notifier).select(payload);
  }
  ref.read(noticesProvider.notifier).clearFor(payload);
}

final openNotifiedProvider = Provider<void Function(String payload)>(
  (ref) =>
      (payload) => openNotified(ref, payload),
);

/// The notification service: turned on once at startup (see `SystemServices`).
/// A message gives a soft own sound and a card in the window, and if the window
/// is not in front, a system notification and flashing on the taskbar.
final messageNotificationsProvider = Provider<void>((ref) {
  final sys = ref.watch(systemNotificationsProvider);
  L10n l() => ref.read(l10nProvider);
  T setting<T extends Object>(Setting<T> s) => ref.read(settingsProvider.notifier).valueOf(s);

  sys.init((payload) {
    openNotified(ref, payload);
    ref.read(onNotificationTapProvider)();
  });

  bool popups() => setting(popupsSetting) && ref.read(appWindowsProvider.notifier).available;

  Future<void> tell({
    required String payload,
    required String address,
    required String title,
    required String text,
  }) async {
    if (setting(messageSoundSetting)) ref.read(soundPlayerProvider).play(AppSound.message);
    if (ref.read(appActiveProvider) || ref.read(activeWindowProvider) != null) {
      if (setting(noticeCardsSetting)) {
        ref.read(noticesProvider.notifier).add(payload: payload, address: address, title: title, text: text);
      }
      return;
    }
    ref.read(flashWindowProvider)();
    if (!setting(notificationsSetting)) return;
    if (popups()) {
      ref.read(popupsProvider.notifier).add(payload: payload, address: address, title: title, text: text);
      return;
    }
    // The title also has the group after the name; its beginning is enough for
    // the letter.
    final image = address.isEmpty ? null : await ref.read(notificationAvatarProvider)(address, title);
    await sys.show(id: payload.hashCode & 0x7fffffff, title: title, body: text, payload: payload, image: image);
  }

  // Incoming call while the window is not in front.
  ref.listen(incomingCallProvider, (prev, next) async {
    if (prev != null && prev.callId != next?.callId) ref.read(popupsProvider.notifier).clearFor(prev.roomId);
    if (next == null || prev?.callId == next.callId) return;
    if (ref.read(appActiveProvider)) return;
    ref.read(flashWindowProvider)();
    if (!setting(notificationsSetting)) return;
    final caller = next.members.where((m) => m.user == next.startedBy).firstOrNull?.name ?? next.startedBy;
    if (popups()) {
      ref
          .read(popupsProvider.notifier)
          .add(
            payload: next.roomId,
            address: next.startedBy,
            title: caller,
            text: l().callIncoming,
            life: Notice.callLife,
          );
      return;
    }
    final image = await ref.read(notificationAvatarProvider)(next.startedBy, caller);
    await sys.show(
      id: next.roomId.hashCode & 0x7fffffff,
      title: caller,
      body: l().callIncoming,
      payload: next.roomId,
      image: image,
    );
  });
  // Secret chat: its text is never shown in a notification.
  listenUpdates(ref, (u) => u.kind == UpdateKind.secret && u.roomId != null && u.title != null, (u) {
    if (setting(notifyModeSetting) == NotifyMode.off) return;
    if (ref.read(mainWindowActiveProvider) && ref.read(selectedSecretProvider) == u.roomId) return;
    final chat = ref.read(clientProvider)?.secretChats().where((c) => c.chatId == u.roomId).firstOrNull;
    unawaited(
      tell(
        payload: '$secretPayload${u.roomId}',
        address: chat?.peer ?? '',
        title: l().secretWith(u.title!),
        text: u.body == 'open' ? l().secretInviteShort : l().notificationNewMessage,
      ),
    );
  });
  listenUpdates(ref, (u) => u.kind == UpdateKind.message && u.roomId != null, (u) {
    final roomId = u.roomId!;
    final show = shouldNotify(
      mode: setting(notifyModeSetting),
      kind: ref.read(clientProvider)?.room(roomId: roomId)?.kind,
      roomOnScreen: ref.read(roomOnScreenProvider),
      roomId: roomId,
    );
    if (!show) return;
    final fallback = l().notificationNewMessage;
    unawaited(
      tell(
        payload: roomId,
        address: u.users.firstOrNull ?? '',
        title: u.title ?? fallback,
        text: setting(notificationPreviewSetting) ? (u.body ?? fallback) : fallback,
      ),
    );
  });
  // The app is in front again: everything is seen in it.
  ref.listen(appActiveProvider, (_, on) {
    if (on) ref.read(popupsProvider.notifier).clear();
  });
  // The chat was opened by the person: remove its cards.
  ref.listen(roomOnScreenProvider, (_, id) {
    if (id != null) ref.read(noticesProvider.notifier).clearFor(id);
  });
});
