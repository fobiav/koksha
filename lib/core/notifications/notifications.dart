// Notifications about new messages: the core sends `UpdateKind.message` and
// `UpdateKind.missed`, here it is decided whether to show it and what a press does.

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../app_active.dart';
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
import 'veil.dart';

export '../app_active.dart';
export 'avatar_file.dart';
export 'notices.dart';
export 'system_notifications.dart';
export 'veil.dart';

/// Start of the `payload` of a secret chat notification (followed by the chat
/// id).
const secretPayload = 'secret:';

final systemNotificationsProvider = Provider<SystemNotifications>(
  (ref) => LocalSystemNotifications(() => ref.read(l10nProvider)),
);

/// The chat the person sees now: the one open in the focused window.
final roomOnScreenProvider = Provider<String?>((ref) {
  return switch (ref.watch(activeWindowProvider)) {
    ChatWindowTarget(:final roomId) => roomId,
    StreamWindowTarget() || PanelWindowTarget() || PopupWindowTarget() => null,
    null when ref.watch(appActiveProvider) => switch (ref.watch(selectedRoomProvider)) {
      final id? when !ref.watch(chatCoveredProvider(id)) => id,
      _ => null,
    },
    null => null,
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

/// Whether a message from a room of [kind] should disturb in [mode]. A mention ([called]) gets
/// through a muted chat too. "Do not disturb" is filtered by the core.
bool shouldNotify({
  required NotifyMode mode,
  required RoomKind? kind,
  required String? roomOnScreen,
  required String roomId,
  bool muted = false,
  bool called = false,
}) => switch (mode) {
  _ when roomOnScreen == roomId => false,
  NotifyMode.off => false,
  _ when called => true,
  _ when muted => false,
  NotifyMode.all => true,
  NotifyMode.personal => kind == null || kind == RoomKind.dm,
};

/// Flash the taskbar button (replaced in tests).
final flashWindowProvider = Provider<void Function()>(
  (ref) => () {
    if (isWindows) flashWindow();
  },
);

/// Open the chat of a notification or card at the new message. A stream in full screen would hide it.
void openNotified(Ref ref, String payload) {
  ref.read(fullscreenStreamProvider.notifier).set(null);
  if (payload.startsWith(secretPayload)) {
    ref.read(selectedSecretProvider.notifier).select(payload.substring(secretPayload.length));
  } else {
    ref.read(selectedRoomProvider.notifier).select(payload);
    ref.read(jumpProvider(payload).notifier).goToNewest();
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

  /// Chats with a system notification that may still be on the screen.
  final told = <String>{};
  int idOf(String payload) => payload.hashCode & 0x7fffffff;

  void forget(String payload) {
    ref.read(noticesProvider.notifier).clearFor(payload);
    ref.read(popupsProvider.notifier).clearFor(payload);
    if (told.remove(payload)) unawaited(sys.hide(idOf(payload)));
  }

  Future<void> tell({
    required String payload,
    required String address,
    required String title,
    required String text,
    Attachment? picture,
    bool call = false,
  }) async {
    final inFront = ref.read(appActiveProvider.notifier).check() || (!call && ref.read(activeWindowProvider) != null);
    final sound = setting(messageSoundSetting);
    final away = setting(awayNotifySetting);
    // A phone with the app away: the system sounds the notification itself, as loud or as silent as
    // the person has made notifications on this phone.
    if (!call && sound && (inFront || !isAndroid || away == AwayNotify.none)) {
      ref.read(soundPlayerProvider).play(AppSound.message);
    }
    if (inFront) {
      if (setting(noticeCardsSetting)) {
        ref
            .read(noticesProvider.notifier)
            .add(payload: payload, address: address, title: title, text: text, picture: picture);
      }
      return;
    }
    ref.read(flashWindowProvider)();
    // A call is always told about: somebody is waiting.
    if (away == AwayNotify.none && !call) return;
    if (away != AwayNotify.system && ref.read(appWindowsProvider.notifier).available) {
      ref
          .read(popupsProvider.notifier)
          .add(payload: payload, address: address, title: title, text: text, picture: picture, call: call);
      return;
    }
    final hide = ref.read(systemNotifyHideProvider);
    final noName = hide == NotifyHide.all, noText = hide != NotifyHide.nothing && !call;
    final (image, file) = await (
      // The title also has the group after the name; its beginning is enough for the letter.
      address.isEmpty || noName ? Future<String?>.value() : ref.read(notificationAvatarProvider)(address, title),
      picture == null || noText
          ? Future<File?>.value()
          : ref.read(noticePictureProvider(picture).future).timeout(const Duration(seconds: 5), onTimeout: () => null),
    ).wait;
    if (!call) told.add(payload);
    await sys.show(
      id: idOf(payload),
      title: noName ? l().appName : title,
      body: noText ? l().notificationNewMessage : text,
      payload: payload,
      image: image,
      picture: file?.path,
      silent: !sound,
    );
  }

  // Incoming call while the window is not in front.
  ref.listen(incomingCallProvider, (prev, next) {
    if (prev != null && prev.callId != next?.callId) ref.read(popupsProvider.notifier).clearFor(prev.roomId);
    if (next == null || prev?.callId == next.callId) return;
    // A phone rings with its own ringtone, see `phoneRingProvider`.
    if (isAndroid || ref.read(appActiveProvider.notifier).check()) return;
    final caller = next.members.where((m) => m.user == next.startedBy).firstOrNull?.name ?? next.startedBy;
    unawaited(tell(payload: next.roomId, address: next.startedBy, title: caller, text: l().callIncoming, call: true));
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
  bool aboutMessage(ClientUpdate u) => u.kind == UpdateKind.message || u.kind == UpdateKind.missed;
  listenUpdates(ref, (u) => aboutMessage(u) && u.roomId != null, (u) {
    // Came while there was no connection, and the person is looking at the chat list with it now.
    if (u.kind == UpdateKind.missed && ref.read(appActiveProvider)) return;
    final roomId = u.roomId!;
    final show = shouldNotify(
      mode: setting(notifyModeSetting),
      kind: ref.read(clientProvider)?.room(roomId: roomId)?.kind,
      roomOnScreen: ref.read(roomOnScreenProvider),
      roomId: roomId,
      muted: u.muted,
      called: switch (u.mention) {
        null => false,
        MentionKind.me => setting(mentionsMeSetting),
        MentionKind.group => setting(mentionsAllSetting),
      },
    );
    if (!show) return;
    final fallback = l().notificationNewMessage;
    unawaited(
      tell(
        payload: roomId,
        address: u.users.firstOrNull ?? '',
        title: u.title ?? fallback,
        text: u.body ?? (u.picture == null ? fallback : l().notificationPicture),
        picture: u.picture,
      ),
    );
  });
  // A chat was read on another device: nothing is left to tell about it.
  listenUpdates(ref, (u) => u.kind == UpdateKind.rooms, (_) {
    final client = ref.read(clientProvider);
    final open = {...told, for (final n in ref.read(noticesProvider)) n.payload};
    for (final id in open) {
      if (!id.startsWith(secretPayload) && client?.room(roomId: id)?.unread == 0) forget(id);
    }
  });
  // The app is in front again: everything is seen in it.
  ref.listen(appActiveProvider, (_, on) {
    if (on) ref.read(popupsProvider.notifier).clear();
  });
  // The chat was opened by the person: remove its cards.
  ref.listen(roomOnScreenProvider, (_, id) {
    if (id != null) forget(id);
  });
});
