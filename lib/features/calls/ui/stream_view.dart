import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/ui/person_avatar.dart';
import 'draw_layer.dart';

/// The picture of a stream or camera without buttons: video with participants'
/// drawings on top. The same in a separate window and in full screen.
class StreamPicture extends ConsumerWidget {
  const StreamPicture({super.key, required this.target, this.drawing = false});

  final StreamWindowTarget target;

  /// Whether one can draw here (whoever showed the picture has the tools).
  final bool drawing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(activeCallProvider);
    final engine = ref.read(activeCallProvider.notifier).engine;
    final name = call?.nameOf(target.identity) ?? '';
    return Stack(
      fit: StackFit.expand,
      children: [
        (target.screen
                ? engine?.screenOf(
                    target.identity,
                    over: CallDrawLayer(board: screenBoard(target.identity), interactive: drawing),
                  )
                : engine?.videoOf(target.identity)) ??
            Center(
              child: PersonAvatar(address: target.identity.split('|').first, name: name, size: 96, dot: false),
            ),
      ],
    );
  }
}

/// Full-screen stream: Esc, a double click or the button returns.
class FullscreenStreamView extends ConsumerStatefulWidget {
  const FullscreenStreamView({super.key, required this.target});

  final StreamWindowTarget target;

  @override
  ConsumerState<FullscreenStreamView> createState() => _FullscreenStreamViewState();
}

class _FullscreenStreamViewState extends ConsumerState<FullscreenStreamView> with DrawTargetOwner {
  @override
  Widget build(BuildContext context) {
    final target = widget.target;
    final l = L10n.of(context);
    final call = ref.watch(activeCallProvider);
    void close() => ref.read(fullscreenStreamProvider.notifier).set(null);
    final name = call?.nameOf(target.identity) ?? '';
    if (call == null) return const SizedBox.shrink();
    final board = screenBoard(target.identity);
    // On the own stream one draws right on the screen, not here.
    final ownPen = board == screenBoard(ref.read(drawingProvider.notifier).me)
        ? ref.read(screenPenProvider.notifier)
        : null;
    final canDraw = target.screen && !(ownPen?.available ?? false);
    offerDrawTarget(canDraw ? board : null);
    final drawing = canDraw && ref.watch(drawingProvider.select((d) => d.drawingOn == board));
    final deafened = ref.watch(selfAudioProvider.select((s) => s.deafened));
    final self = ref.read(selfAudioProvider.notifier);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (drawing)
              Padding(
                padding: const EdgeInsets.all(8),
                child: CallDrawToolbar(board: board),
              ),
            Expanded(
              child: AppVideoTile(
                name: target.screen ? l.callScreenOf(name) : name,
                seed: target.identity.split('|').first,
                icon: target.screen ? AppIcons.screenShare : null,
                video: StreamPicture(target: target, drawing: drawing),
                onDoubleTap: drawing ? null : close,
                tools: [AppTileTool(icon: AppIcons.close, tooltip: l.callFullscreenExit, onPressed: close)],
                bottom: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 10,
                  children: [
                    AppRoundButton(
                      icon: call.micOn ? AppIcons.mic : AppIcons.micOff,
                      tooltip: call.micOn ? l.callMicOff : l.callMicOn,
                      tone: call.micOn ? AppRoundTone.normal : AppRoundTone.active,
                      size: 44,
                      onPressed: self.toggleMic,
                    ),
                    AppRoundButton(
                      icon: deafened ? AppIcons.headphonesOff : AppIcons.headphones,
                      tooltip: deafened ? l.callSoundOn : l.callSoundOff,
                      tone: deafened ? AppRoundTone.active : AppRoundTone.normal,
                      size: 44,
                      onPressed: self.toggleDeafen,
                    ),
                    if (canDraw)
                      AppRoundButton(
                        icon: AppIcons.draw,
                        tooltip: drawing ? l.callDrawStop : l.callDraw,
                        tone: drawing ? AppRoundTone.active : AppRoundTone.normal,
                        size: 44,
                        onPressed: () => toggleDrawingOn(context, ref, board),
                      ),
                    AppRoundButton(
                      icon: AppIcons.callEnd,
                      tooltip: l.callHangUp,
                      tone: AppRoundTone.danger,
                      size: 44,
                      onPressed: ref.read(activeCallProvider.notifier).leave,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
