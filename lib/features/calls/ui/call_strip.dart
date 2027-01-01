import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/secret.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/ui/texts.dart';

/// The current call under any screen of the compact window, unless the call itself is open: the
/// microphone and the sound are always at hand.
class CallStrip extends ConsumerWidget {
  const CallStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(activeCallProvider);
    if (call == null) return const SizedBox.shrink();
    final chat = ref.watch(voiceChatProvider);
    final open = ref.watch(selectedRoomProvider) == call.roomId && ref.watch(selectedSecretProvider) == null && !chat;
    if (open) return const SizedBox.shrink();
    final l = L10n.of(context);
    final room = ref.read(clientProvider)?.room(roomId: call.roomId);
    final mic = ref.watch(micOpenProvider);
    final deafened = ref.watch(selfAudioProvider.select((s) => s.deafened));
    final self = ref.read(selfAudioProvider.notifier);
    return AppCallStrip(
      place: room == null ? '' : roomTitle(room, l),
      since: DateTime.fromMillisecondsSinceEpoch(call.call.startedAt),
      connected: call.phase == CallPhase.live,
      openTooltip: l.callOpen,
      onOpen: () {
        ref.read(voiceChatProvider.notifier).hide();
        ref.read(selectedSecretProvider.notifier).select(null);
        ref.read(selectedRoomProvider.notifier).select(call.roomId);
      },
      actions: [
        AppVoiceAction(
          icon: mic ? AppIcons.mic : AppIcons.micOff,
          tooltip: mic ? l.callMicOff : l.callMicOn,
          on: !mic,
          onPressed: self.toggleMic,
        ),
        AppVoiceAction(
          icon: deafened ? AppIcons.headphonesOff : AppIcons.headphones,
          tooltip: deafened ? l.callSoundOn : l.callSoundOff,
          on: deafened,
          onPressed: self.toggleDeafen,
        ),
      ],
      leaveTooltip: l.callHangUp,
      onLeave: ref.read(activeCallProvider.notifier).leave,
    );
  }
}
