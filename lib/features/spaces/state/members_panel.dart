// Member list to the right of the channel: a strip of avatars or names.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/messaging/messaging.dart';

class MembersPanel {
  const MembersPanel({this.open = true, this.wide = false});

  /// The strip is shown (a narrow window has only [wide]).
  final bool open;

  /// The list with names is expanded.
  final bool wide;

  bool shown({required bool roomy}) => open && (roomy || wide);
}

class MembersPanelController extends Notifier<MembersPanel> {
  @override
  MembersPanel build() {
    // Another channel was opened: the list collapses back.
    ref.listen(selectedRoomProvider, (_, _) => expand(false));
    return const MembersPanel();
  }

  void expand(bool wide) => state = MembersPanel(open: state.open, wide: wide);

  /// The button in the channel header.
  void toggle({required bool roomy}) =>
      state = roomy ? MembersPanel(open: !state.open) : MembersPanel(wide: !state.wide || !state.open);
}

final membersPanelProvider = NotifierProvider<MembersPanelController, MembersPanel>(MembersPanelController.new);

/// Whether the window is wide enough for the strip next to the chat.
bool membersRoomy(BuildContext context) => MediaQuery.sizeOf(context).width >= 760;

/// Whether the voice channel chat is open next to the call stage.
class VoiceChat extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void show() => state = true;
}

final voiceChatProvider = NotifierProvider<VoiceChat, bool>(VoiceChat.new);
