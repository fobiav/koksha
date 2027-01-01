import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/ui/person_avatar.dart';
import 'call_volume.dart';
import 'draw_layer.dart';
import 'remote_surface.dart';
import 'stream_lag_panel.dart';

/// A stream that can be brought closer. Not while it is controlled: the wheel is for the other
/// computer then.
class StreamZoom extends StatelessWidget {
  const StreamZoom({
    super.key,
    required this.enabled,
    this.drawing = false,
    this.edge = true,
    this.strip = false,
    required this.child,
  });

  final bool enabled;

  /// The mouse draws and does not move the picture.
  final bool drawing;

  /// The buttons of the call lie over the picture.
  final bool edge;

  /// The button of the strip of tiles lies in the same corner.
  final bool strip;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => AppZoom(
      enabled: enabled,
      drag: !drawing,
      label: L10n.of(context).zoomReset,
      inset: (edge && box.maxWidth < 760 ? 72 : 8) + (strip ? 36 : 0),
      child: child,
    ),
  );
}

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
    final controlling = ref.watch(remoteControlProvider.select((s) => s.controlling == target.identity));
    return Stack(
      fit: StackFit.expand,
      children: [
        (target.screen
                ? StreamZoom(
                    enabled: !controlling,
                    drawing: drawing,
                    child:
                        engine?.screenOf(
                          target.identity,
                          over: StreamLayers(identity: target.identity, drawing: drawing),
                        ) ??
                        const SizedBox.shrink(),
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
    final p = call.participants.where((p) => p.identity == target.identity).firstOrNull;
    final mine = p?.local ?? false;
    final control = ref.watch(remoteControlProvider);
    final remote = ref.read(remoteControlProvider.notifier);
    final controlling = target.screen && control.controlling == target.identity;
    final asked = control.pending == target.identity;
    final windows = ref.read(appWindowsProvider.notifier);
    void popOut({bool mini = false}) {
      close();
      windows.open(target, target.screen ? l.callScreenOf(name) : name, mini: mini);
    }

    final tools = [
      if (canDraw && !controlling)
        AppTileTool(
          icon: AppIcons.draw,
          tooltip: drawing ? l.callDrawStop : l.callDraw,
          active: drawing,
          onPressed: () => toggleDrawingOn(context, ref, board),
        ),
      if (target.screen && !mine)
        AppTileTool(
          icon: AppIcons.remoteControl,
          tooltip: controlling
              ? l.callControlStop
              : asked
              ? l.callControlWaiting
              : l.callControl,
          active: controlling || asked,
          onPressed: controlling || asked
              ? remote.release
              : control.controlling == null && control.pending == null
              ? () => remote.ask(target.identity)
              : null,
        ),
      if (p != null && !mine)
        AppTileTool.menu(
          icon: AppIcons.voiceChannel,
          tooltip: target.screen ? l.screenVolume : l.callVolume,
          onMenu: (at) => showVolumeMenu(context, ref, p.user, at),
        ),
      if (windows.available && !mine) ...[
        AppTileTool(icon: AppIcons.newWindow, tooltip: l.windowOpenStream, onPressed: popOut),
        AppTileTool(icon: AppIcons.miniWindow, tooltip: l.windowOpenMini, onPressed: () => popOut(mini: true)),
      ],
      if (target.screen && !mine && (p?.screenSound ?? false))
        AppTileTool(
          icon: AppIcons.headphones,
          tooltip: l.callSoundOnly,
          onPressed: () {
            close();
            ref.read(activeCallProvider.notifier).watchScreen(target.identity, ScreenWatch.sound);
          },
        ),
      AppTileTool(icon: AppIcons.close, tooltip: l.callFullscreenExit, onPressed: close),
    ];
    Future<void> menu(Offset at) async {
      final chosen = await showAppMenu<AppTileTool>(context, at, [
        if (p != null && !mine) ...volumeItems(ref, l, p.user),
        for (final t in tools)
          if (t.onPressed != null) AppMenuItem(t, t.tooltip, icon: t.icon),
      ]);
      chosen?.onPressed?.call();
    }

    return CallbackShortcuts(
      // While controlling, Esc goes to the other computer.
      bindings: {if (!controlling) const SingleActivator(LogicalKeyboardKey.escape): close},
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AppIdle(
                enabled: !drawing && !controlling,
                child: AppVideoTile(
                  edge: true,
                  name: target.screen ? l.callScreenOf(name) : name,
                  seed: target.identity.split('|').first,
                  icon: target.screen ? AppIcons.screenShare : null,
                  video: Stack(
                    fit: StackFit.expand,
                    children: [
                      StreamPicture(target: target, drawing: drawing),
                      if (controlling) RemoteControlSurface(identity: target.identity, aspect: control.aspect),
                    ],
                  ),
                  panel: target.screen && ref.watch(controlTuningProvider.select((t) => t.overlay))
                      ? StreamLagPanel(identity: target.identity)
                      : null,
                  onDoubleTap: drawing || controlling ? null : close,
                  onMenu: controlling || drawing ? null : menu,
                  tools: tools,
                  bottom: _CallButtons(board: canDraw ? board : null),
                ),
              ),
            ),
            if (drawing)
              Padding(
                padding: const EdgeInsets.all(8),
                child: CallDrawToolbar(board: board),
              ),
          ],
        ),
      ),
    );
  }
}

/// The shared board on the whole screen, with the same tools as in the call.
class FullscreenBoardView extends ConsumerStatefulWidget {
  const FullscreenBoardView({super.key});

  @override
  ConsumerState<FullscreenBoardView> createState() => _FullscreenBoardViewState();
}

class _FullscreenBoardViewState extends ConsumerState<FullscreenBoardView> with DrawTargetOwner {
  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    void close() => ref.read(fullscreenStreamProvider.notifier).set(null);
    offerDrawTarget(sharedBoard);
    final drawing = ref.watch(drawingProvider.select((d) => d.drawingOn == sharedBoard));
    const buttons = _CallButtons(board: sharedBoard);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AppIdle(
                enabled: !drawing,
                child: AppVideoTile(
                  edge: true,
                  name: l.callBoard,
                  seed: sharedBoard,
                  icon: AppIcons.board,
                  video: CallDrawLayer(board: sharedBoard, interactive: drawing),
                  onDoubleTap: drawing ? null : close,
                  tools: [AppTileTool(icon: AppIcons.close, tooltip: l.callFullscreenExit, onPressed: close)],
                  bottom: drawing ? null : buttons,
                ),
              ),
            ),
            // While drawing nothing may lie over the board.
            if (drawing) ...const [
              Padding(
                padding: EdgeInsets.all(8),
                child: CallDrawToolbar(board: sharedBoard),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Center(child: buttons),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The main call buttons of a full-screen view.
class _CallButtons extends ConsumerWidget {
  const _CallButtons({required this.board});

  /// What can be drawn on here (`null`: nothing).
  final String? board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final micOn = ref.watch(activeCallProvider.select((c) => c?.micOn ?? false));
    final deafened = ref.watch(selfAudioProvider.select((s) => s.deafened));
    final self = ref.read(selfAudioProvider.notifier);
    final board = this.board;
    final drawing = board != null && ref.watch(drawingProvider.select((d) => d.drawingOn == board));
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        AppRoundButton(
          icon: micOn ? AppIcons.mic : AppIcons.micOff,
          tooltip: micOn ? l.callMicOff : l.callMicOn,
          tone: micOn ? AppRoundTone.normal : AppRoundTone.active,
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
        if (board != null)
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
    );
  }
}
