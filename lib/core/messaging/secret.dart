// Secret chats: everything is in the core's memory, here are only the lists for
// the screen and the open chat. The core reports changes with
// `UpdateKind.secret`.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../accounts/accounts.dart';
import '../rust/bridge/api/app.dart' as core;
import '../windows/windows.dart';
import 'messaging.dart';

/// Secret chats, newest first.
class SecretChatsNotifier extends Notifier<List<SecretChatItem>> {
  @override
  List<SecretChatItem> build() {
    final c = ref.watch(clientProvider);
    listenUpdates(ref, (u) => u.kind == UpdateKind.secret, (_) => state = c?.secretChats() ?? const []);
    // Names of the other people may have been loaded meanwhile.
    listenUpdates(ref, (u) => u.kind == UpdateKind.contacts, (_) => state = c?.secretChats() ?? const []);
    return c?.secretChats() ?? const [];
  }

  void reload() => state = ref.read(clientProvider)?.secretChats() ?? const [];
}

final secretChatsProvider = NotifierProvider<SecretChatsNotifier, List<SecretChatItem>>(SecretChatsNotifier.new);

/// Messages of the open secret chat.
class SecretMessagesNotifier extends Notifier<List<SecretMessage>> {
  SecretMessagesNotifier(this.chatId);

  final String chatId;

  @override
  List<SecretMessage> build() {
    final c = ref.watch(clientProvider);
    listenUpdates(
      ref,
      (u) => u.kind == UpdateKind.secret && u.roomId == chatId,
      (_) => state = c?.secretMessages(chatId: chatId) ?? const [],
    );
    return c?.secretMessages(chatId: chatId) ?? const [];
  }

  void reload() => state = ref.read(clientProvider)?.secretMessages(chatId: chatId) ?? const [];
}

final secretMessagesProvider = NotifierProvider.autoDispose.family<SecretMessagesNotifier, List<SecretMessage>, String>(
  SecretMessagesNotifier.new,
);

/// The open secret chat (instead of an ordinary one in the "Chats" section).
class SelectedSecret extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(currentSessionProvider);
    // An ordinary chat was opened: the secret one leaves the screen.
    ref.listen(selectedRoomProvider, (_, next) {
      if (next != null) state = null;
    });
    return null;
  }

  void select(String? chatId) {
    if (chatId != null) ref.read(selectedRoomProvider.notifier).select(null);
    state = chatId;
  }
}

final selectedSecretProvider = NotifierProvider<SelectedSecret, String?>(SelectedSecret.new);

/// Turn the protection of windows from screenshots on or off (replaced in
/// tests).
final captureProtectionProvider = Provider<bool Function(bool on)>(
  (ref) =>
      (on) => core.setCaptureProtection(on_: on),
);

/// While there is an unclosed secret chat, the app windows are excluded from
/// screenshots and screen recording (Windows).
final secretProtectionProvider = Provider<void>((ref) {
  final protect = ref.watch(captureProtectionProvider);
  var on = false;
  void apply(List<SecretChatItem> chats) {
    final want = chats.any((c) => c.state != SecretState.closed);
    if (want == on) return;
    on = want;
    protect(on);
  }

  ref.listen(secretChatsProvider, (_, next) => apply(next), fireImmediately: true);
  // A window opened later has not got the protection yet.
  ref.listen(appWindowsProvider.select((w) => w.length), (prev, next) {
    if (on && next > (prev ?? 0)) protect(true);
  });
  ref.onDispose(() {
    if (on) protect(false);
  });
});
