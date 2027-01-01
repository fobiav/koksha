/// Which part of a room with a call is seen in the main window: the stage
/// alone or the chat with it.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../desktop/compact.dart';
import '../messaging/messaging.dart';
import '../platform.dart';
import 'calls.dart';

/// Whether the chat is open next to a stage that takes the whole place: of a
/// voice channel, of a call on a phone, of an expanded call.
class VoiceChat extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void show() => state = true;
  void hide() => state = false;
}

final voiceChatProvider = NotifierProvider<VoiceChat, bool>(VoiceChat.new);

/// Whether a call of a chat takes the whole place, as in a voice channel. The
/// next call starts above the messages again.
class ExpandedCall extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(activeCallProvider.select((c) => c?.roomId));
    return false;
  }

  void toggle() {
    state = !state;
    if (state) ref.read(voiceChatProvider.notifier).hide();
  }
}

final expandedCallProvider = NotifierProvider<ExpandedCall, bool>(ExpandedCall.new);

/// Whether the chat of a room is covered by its call: new messages there are
/// not seen, so they are not read either and are told about.
final chatCoveredProvider = Provider.family<bool, String>((ref, roomId) {
  if (ref.watch(voiceChatProvider)) return false;
  if (ref.watch(clientProvider)?.room(roomId: roomId)?.channel?.voice ?? false) return true;
  return ref.watch(activeCallProvider.select((c) => c?.roomId == roomId)) &&
      (isAndroid || ref.watch(compactProvider).on || ref.watch(expandedCallProvider));
});
