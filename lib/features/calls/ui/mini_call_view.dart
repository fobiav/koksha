import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/messaging/avatars.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import 'remote_surface.dart';

/// Whom to show in the small window: a stream I watch, else the one speaking,
/// else the other person, else myself.
EngineParticipant? miniFocus(List<EngineParticipant> people) {
  final others = people.where((p) => !p.local);
  return others.where((p) => p.screenOn && p.watching).firstOrNull ??
      others.where((p) => p.speaking).firstOrNull ??
      others.firstOrNull ??
      people.firstOrNull;
}

/// The call in a small always-on-top window: one tile and the main buttons.
class MiniCallView extends ConsumerWidget {
  const MiniCallView({super.key, required this.call});

  final ActiveCall call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final ctl = ref.read(activeCallProvider.notifier);
    final engine = ctl.engine;
    final p = miniFocus(call.participants);
    final screen = p != null && !p.local && p.screenOn && p.watching;
    final name = p == null ? '' : (p.local ? l.callYou : call.nameOf(p.identity));
    return ColoredBox(
      color: t.colors.background,
      child: Padding(
        padding: EdgeInsets.all(t.space.xs),
        child: Column(
          children: [
            Expanded(
              child: p == null
                  ? const SizedBox.expand()
                  : AppVideoTile(
                      name: screen ? l.callScreenOf(name) : name,
                      seed: p.user,
                      image: ref.watch(personImageProvider(p.user)),
                      icon: screen ? AppIcons.screenShare : null,
                      speaking: !screen && p.speaking,
                      muted: !screen && !p.micOn,
                      video: screen
                          ? engine?.screenOf(p.identity, over: StreamLayers(identity: p.identity))
                          : (p.cameraOn ? engine?.videoOf(p.identity) : null),
                    ),
            ),
            const AppGap.xs(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                AppIconButton(
                  icon: call.micOn ? AppIcons.mic : AppIcons.micOff,
                  tooltip: call.micOn ? l.callMicOff : l.callMicOn,
                  active: !call.micOn,
                  onPressed: ref.read(selfAudioProvider.notifier).toggleMic,
                ),
                AppIconButton(
                  icon: AppIcons.miniWindowExit,
                  tooltip: l.callMiniExit,
                  onPressed: () => ref.read(miniCallProvider.notifier).set(false),
                ),
                AppIconButton(icon: AppIcons.callEnd, tooltip: l.callHangUp, onPressed: ctl.leave),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
