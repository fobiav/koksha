import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/errors.dart';
import '../../../core/messaging/avatars.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/platform.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_request.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../contacts/ui/person_menu.dart';
import '../../settings/ui/connection_panel.dart';
import 'call_actions.dart';
import 'call_buttons.dart';
import 'call_volume.dart';
import 'code_dialog.dart';
import 'draw_layer.dart';
import 'remote_surface.dart';

/// A call tile: a participant's camera, their stream or the common board.
class _Tile {
  const _Tile(this.key, this.participant, {this.screen = false, this.board = false});

  final String key;
  final EngineParticipant participant;
  final bool screen;
  final bool board;

  /// The drawing board of this tile (`null`: cameras cannot be drawn on).
  String? get drawBoard => board ? sharedBoard : (screen ? screenBoard(participant.identity) : null);
}

/// The call stage: tiles of participants and their streams, controls. Above a
/// chat (`compact`) it has its own height, in a voice channel it takes all the
/// space.
class CallPanel extends ConsumerStatefulWidget {
  const CallPanel({super.key, required this.call, this.compact = true, this.maxHeight = double.infinity});

  final ActiveCall call;
  final bool compact;

  /// The stage never gets higher, even if stretched: the chat is below.
  final double maxHeight;

  @override
  ConsumerState<CallPanel> createState() => _CallPanelState();
}

class _CallPanelState extends ConsumerState<CallPanel> {
  /// The chosen large tile; `null` means it is chosen automatically.
  String? _focus;

  @override
  Widget build(BuildContext context) {
    final call = widget.call;
    final l = L10n.of(context);
    final self = ref.read(selfAudioProvider.notifier);
    final deafened = ref.watch(selfAudioProvider).deafened;
    final ctl = ref.read(activeCallProvider.notifier);
    final engine = ctl.engine;
    final people = call.participants;
    final status = switch (call.phase) {
      CallPhase.connecting => l.callConnecting,
      CallPhase.waitingKey => l.callWaitingKey,
      CallPhase.live when people.length <= 1 => l.callWaiting,
      CallPhase.live => l.callEncrypted,
      CallPhase.ended => '',
    };

    final drawing = ref.watch(drawingProvider);
    final draw = ref.read(drawingProvider.notifier);
    final me = people.where((p) => p.local).firstOrNull;
    final showBoard = drawing.boardOpen || drawing.used.contains(sharedBoard);
    final tiles = [
      if (showBoard && me != null) _Tile('board', me, board: true),
      for (final p in people)
        // The viewer turned the picture off: the equalizer at the avatar
        // remains.
        if (p.screenOn && !p.listening) _Tile('s:${p.identity}', p, screen: true),
      for (final p in people) _Tile('c:${p.identity}', p),
    ];
    // With a stream, camera or board one tile is large and the rest form a
    // strip below; with people only it is a grid. The large one: the chosen,
    // else the stream I watch, the board, a camera, someone's stream with
    // "Watch".
    bool video(_Tile x) => x.board || x.screen || x.participant.cameraOn;
    final views = tiles.where(video).toList();
    int rank(_Tile x) => x.board
        ? 1
        : x.screen
        ? (x.participant.local ? 2 : (x.participant.watching ? 0 : 4))
        : 3;
    final focus =
        views.where((x) => x.key == _focus).firstOrNull ??
        (views.isEmpty ? null : views.reduce((a, b) => rank(b) < rank(a) ? b : a));
    // What was moved to a separate window only takes up space here.
    final popped = ref.watch(appWindowsProvider).map((o) => o.target).toSet();
    final focusHere =
        focus != null && !popped.contains(StreamWindowTarget(focus.participant.identity, screen: focus.screen));
    // Drawing is possible on an expanded tile of a stream (that I watch) or the
    // board. On the own stream only right on the screen: a drawing in the tile
    // would end up there too.
    final pen = ref.read(screenPenProvider.notifier);
    final ownScreen = focus != null && focus.screen && focus.participant.local && pen.available;
    final drawTarget =
        focus != null && !ownScreen && (focus.board || (focus.screen && focusHere && focus.participant.watching))
        ? focus.drawBoard
        : null;
    final ctlState = ref.watch(remoteControlProvider);
    final remote = ref.read(remoteControlProvider.notifier);
    // An expanded stream of someone else that I watch can be controlled.
    final ctlTarget =
        focus != null && focusHere && focus.screen && focus.participant.watching && !focus.participant.local
        ? focus.participant.identity
        : null;
    final controllingHere = ctlTarget != null && ctlState.controlling == ctlTarget;
    final drawingHere = drawTarget != null && drawing.drawingOn == drawTarget && !controllingHere;
    final rec = ref.watch(recordingProvider);
    final recCtl = ref.read(recordingProvider.notifier);
    String names(List<String> ids) => ids.map(call.nameOf).toSet().join(', ');

    final recNotes = [
      if (rec.recording) l.callRecording,
      if (rec.stream != null) l.callRecordingStream,
      if (rec.recorders.isNotEmpty) l.callRecordingBy(names(rec.recorders)),
      if (rec.streamRecorders.isNotEmpty) l.callRecordingStreamBy(names(rec.streamRecorders)),
    ];

    final ping = ref.watch(callStatsProvider.select((s) => s.value?.ping));
    final mutedByAdmin = {
      for (final m in call.call.members)
        if (m.muted) m.user,
    };
    bool canPopOut(_Tile x) => _canPopOut(ref, x);
    void popOut(_Tile x) => _popOut(ref, l, call, x);

    Widget surface(String board) =>
        CallDrawLayer(board: board, interactive: focus?.drawBoard == board && !controllingHere);

    void full(_Tile x) =>
        ref.read(fullscreenStreamProvider.notifier).set(StreamWindowTarget(x.participant.identity, screen: x.screen));
    VoidCallback? choose(_Tile x) => x.key != focus?.key && video(x) ? () => setState(() => _focus = x.key) : null;

    AppTileTool drawTool() => AppTileTool(
      icon: AppIcons.draw,
      tooltip: drawingHere ? l.callDrawStop : l.callDraw,
      active: drawingHere,
      onPressed: drawTarget == null ? null : () => toggleDrawingOn(context, ref, drawTarget),
    );
    List<AppTileTool> tools(_Tile x, String name) {
      final p = x.participant;
      final waiting = ctlState.pending == p.identity;
      return [
        if (x.screen && drawTarget != null && !controllingHere) drawTool(),
        if (x.screen && ownScreen)
          AppTileTool(
            icon: AppIcons.draw,
            tooltip: ref.watch(screenPenProvider) ? l.penStop : l.penStart,
            active: ref.watch(screenPenProvider),
            onPressed: pen.toggle,
          ),
        if (ctlTarget != null)
          AppTileTool(
            icon: AppIcons.remoteControl,
            tooltip: controllingHere
                ? l.callControlStop
                : waiting
                ? l.callControlWaiting
                : l.callControl,
            active: controllingHere || waiting,
            onPressed: controllingHere || waiting
                ? remote.release
                : ctlState.controlling == null && ctlState.pending == null
                ? () => remote.ask(ctlTarget)
                : null,
          ),
        if (!p.local)
          AppTileTool(
            icon: AppIcons.voiceChannel,
            tooltip: l.callVolume,
            onPressed: () => showVolumeDialog(context, ref, p.user, name, screen: x.screen),
          ),
        if (canPopOut(x))
          AppTileTool(icon: AppIcons.newWindow, tooltip: l.windowOpenStream, onPressed: () => popOut(x)),
        if (canPopOut(x))
          AppTileTool(
            icon: AppIcons.miniWindow,
            tooltip: l.windowOpenMini,
            onPressed: () => _popOut(ref, l, call, x, mini: true),
          ),
        AppTileTool(icon: AppIcons.expand, tooltip: l.callFullscreen, onPressed: () => full(x)),
        if (x.screen && !p.local)
          AppTileTool(
            icon: AppIcons.close,
            tooltip: l.callUnwatch,
            onPressed: () => ctl.watchScreen(p.identity, ScreenWatch.off),
          ),
      ];
    }

    Widget tile(_Tile x) {
      final small = focus != null && x.key != focus.key;
      if (x.board) {
        return AppVideoTile(
          name: l.callBoard,
          seed: 'board',
          icon: AppIcons.board,
          small: small,
          video: surface(sharedBoard),
          onTap: choose(x),
          tools: small
              ? const []
              : [
                  drawTool(),
                  AppTileTool(icon: AppIcons.close, tooltip: l.callBoardClose, onPressed: () => draw.openBoard(false)),
                ],
        );
      }
      final p = x.participant;
      final name = p.local ? l.callYouNamed(call.nameOf(p.identity)) : call.nameOf(p.identity);
      // Moved to a separate window: not drawn here a second time.
      final target = StreamWindowTarget(p.identity, screen: x.screen);
      if (popped.contains(target)) {
        return AppVideoTile(
          name: x.screen ? l.callScreenOf(name) : name,
          seed: p.user,
          image: ref.watch(personImageProvider(p.user)),
          speaking: !x.screen && p.speaking,
          muted: !x.screen && !p.micOn,
          icon: x.screen ? AppIcons.screenShare : null,
          small: small,
          onTap: choose(x),
          action: small
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppText(x.screen ? l.windowScreenAway : l.windowCameraAway),
                    const AppGap.s(),
                    AppButton(
                      label: l.windowBack,
                      onPressed: () => ref.read(appWindowsProvider.notifier).close(target),
                    ),
                  ],
                ),
        );
      }
      // Someone's stream is loaded only after "Watch".
      final unwatched = x.screen && !p.watching;
      // Stream sound without the picture: an equalizer at the person's avatar.
      final ring = !x.screen && (p.local ? p.soundOnly : p.listening);
      final soundTile = !x.screen && (p.soundOnly || p.listening);
      return AppVideoTile(
        name: x.screen ? l.callScreenOf(name) : name,
        seed: p.user,
        image: ref.watch(personImageProvider(p.user)),
        small: small,
        video: unwatched
            ? null
            : x.screen
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ?engine?.screenOf(p.identity, over: surface(screenBoard(p.identity))),
                  if (ctlState.controlling == p.identity && focus?.key == x.key)
                    RemoteControlSurface(aspect: ctlState.aspect),
                ],
              )
            : (p.cameraOn ? engine?.videoOf(p.identity) : null),
        around: ring ? (avatar) => ScreenSoundRing(identity: p.identity, child: avatar) : null,
        note: !soundTile
            ? (!x.screen && mutedByAdmin.contains(p.user) ? l.callMutedByAdmin : null)
            : !p.soundOnly
            ? l.screenVideoOffByMe
            : p.local
            ? l.screenSoundOnlyMine
            : l.screenSoundOnlyOf,
        quality: x.screen ? null : linkQualityLevel(p.quality),
        qualityHint: linkQualityLabel(p.quality, l),
        speaking: !x.screen && p.speaking,
        muted: !x.screen && !p.micOn,
        icon: x.screen ? AppIcons.screenShare : null,
        action: unwatched
            ? AppButton(
                label: l.callWatch,
                icon: AppIcons.play,
                variant: small ? AppButtonVariant.secondary : AppButtonVariant.primary,
                onPressed: () {
                  setState(() => _focus = x.key);
                  ctl.watchScreen(p.identity, ScreenWatch.full);
                },
              )
            : null,
        onTap:
            choose(x) ??
            // Pressing a person opens their volume.
            (!video(x) && !p.local ? () => showVolumeDialog(context, ref, p.user, name) : null),
        onDoubleTap: !small && video(x) && !unwatched && !drawingHere && !controllingHere ? () => full(x) : null,
        tools: small || unwatched
            ? const []
            : [
                if (soundTile && !p.local) ...[
                  if (p.screenOn)
                    AppTileTool(
                      icon: AppIcons.play,
                      tooltip: l.callWatch,
                      onPressed: () {
                        setState(() => _focus = 's:${p.identity}');
                        ctl.watchScreen(p.identity, ScreenWatch.full);
                      },
                    ),
                  AppTileTool(
                    icon: p.listening ? AppIcons.headphonesOff : AppIcons.headphones,
                    tooltip: p.listening ? l.screenUnlisten : l.screenListen,
                    onPressed: () => ctl.watchScreen(p.identity, p.listening ? ScreenWatch.off : ScreenWatch.sound),
                  ),
                ],
                if (video(x)) ...tools(x, name),
              ],
        onMenu: p.local ? null : (at) => _tileMenu(context, x, name, at),
      );
    }

    Widget ask(IconData icon, AppIconTone tone, String text, List<Widget> actions) => Row(
      children: [
        AppIcon(icon, tone: tone, size: 14),
        const AppGap.xs(),
        Expanded(child: AppText(text, maxLines: 2)),
        ...actions,
      ],
    );

    final main = focus;
    // In a call above a chat, people without a camera under the stream only get
    // in the way.
    final strip = [
      for (final x in tiles)
        if (x.key != main?.key && (video(x) || !widget.compact)) x,
    ];
    final size = main == null ? stageHeightProvider : stageScreenHeightProvider;
    final height = min(ref.watch(size), widget.maxHeight);

    return LayoutBuilder(
      builder: (context, box) {
        // The board is not wider than 16:9: the tools have space at the side,
        // not over it.
        final toolsBeside = drawTarget == sharedBoard && !drawing.collapsed && box.maxWidth > 640;
        return AppStage(
          height: widget.compact ? height : null,
          onResize: widget.compact ? (dy) => ref.read(size.notifier).drag(dy, from: height) : null,
          onResizeEnd: ref.read(size.notifier).save,
          header: [
            Row(
              children: [
                AppIconButton(
                  icon: AppIcons.lock,
                  tooltip: l.codeTitle,
                  size: 24,
                  iconSize: 14,
                  onPressed: ctl.code == null ? null : () => showCodeDialog(context, ctl.code!),
                ),
                const AppGap.xs(),
                Expanded(child: AppText.caption(status, maxLines: 1)),
                if (ping != null) ...[
                  AppPingChip(
                    ms: ping,
                    label: l.statMs(ping),
                    tooltip: l.statOpen,
                    onTap: () => ref.read(settingsRequestProvider.notifier).open(SettingsSection.connection),
                  ),
                  const AppGap.s(),
                ],
                if (ctlState.controlling case final target?) ...[
                  AppText.caption(l.callControllingHint(call.nameOf(target)), maxLines: 1),
                  const AppGap.s(),
                ],
                if (recNotes.isNotEmpty) ...[
                  const AppIcon(AppIcons.record, tone: AppIconTone.danger, size: 12),
                  const AppGap.xs(),
                  AppText.caption(recNotes.join(' · '), maxLines: 1),
                ],
                if (ref.read(miniCallProvider.notifier).available)
                  AppIconButton(
                    icon: AppIcons.miniWindow,
                    tooltip: l.callMini,
                    size: 24,
                    iconSize: 16,
                    onPressed: () => ref.read(miniCallProvider.notifier).set(true),
                  ),
              ],
            ),
            if (ctlState.controlledBy case final by?)
              ask(AppIcons.remoteControl, AppIconTone.warning, l.callControlledBy(call.nameOf(by)), [
                AppButton(label: l.callControlRevoke, variant: AppButtonVariant.danger, onPressed: remote.revoke),
              ]),
            for (final who in ctlState.requests)
              ask(AppIcons.remoteControl, AppIconTone.warning, l.callControlAsk(call.nameOf(who)), [
                AppButton(label: l.callControlDeny, variant: AppButtonVariant.ghost, onPressed: () => remote.deny(who)),
                const AppGap.xs(),
                AppButton(
                  label: l.callControlAllow,
                  variant: AppButtonVariant.primary,
                  onPressed: () => remote.allow(who),
                ),
              ]),
            for (final r in rec.requests)
              ask(AppIcons.record, AppIconTone.danger, l.callRecordAsk(call.nameOf(r.identity)), [
                AppButton(
                  label: l.callRecordDeny,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => recCtl.answer(r, false),
                ),
                const AppGap.xs(),
                AppButton(
                  label: l.callRecordAllow,
                  variant: AppButtonVariant.primary,
                  onPressed: () => recCtl.answer(r, true),
                ),
              ]),
            if (drawingHere && !toolsBeside) CallDrawToolbar(board: drawTarget),
          ],
          buttons: [
            CallMicButton(call: call),
            AppRoundButton(
              icon: deafened ? AppIcons.headphonesOff : AppIcons.headphones,
              tooltip: deafened ? l.callSoundOn : l.callSoundOff,
              tone: deafened ? AppRoundTone.active : AppRoundTone.normal,
              onPressed: self.toggleDeafen,
            ),
            CallCameraButton(call: call),
            if (isDesktop) CallScreenButton(call: call),
            AppRoundButton(
              icon: AppIcons.board,
              tooltip: drawing.boardOpen ? l.callBoardClose : l.callBoardOpen,
              tone: drawing.boardOpen ? AppRoundTone.success : AppRoundTone.normal,
              onPressed: () {
                final open = !drawing.boardOpen;
                draw.openBoard(open);
                setState(() => _focus = open ? 'board' : null);
              },
            ),
            if (recCtl.supported) CallRecordButton(call: call),
            AppRoundButton(
              icon: AppIcons.callEnd,
              tooltip: l.callHangUp,
              tone: AppRoundTone.danger,
              onPressed: ctl.leave,
            ),
          ],
          side: drawingHere && toolsBeside ? CallDrawToolbar(board: drawTarget) : null,
          child: main == null
              ? AppStageGrid(children: [for (final x in tiles) tile(x)])
              : AppStageFocus(main: tile(main), strip: [for (final x in strip) tile(x)]),
        );
      },
    );
  }

  /// Menu of someone's tile: the person's volume, "Stop watching" for a stream.
  Future<void> _tileMenu(BuildContext context, _Tile x, String name, Offset at) async {
    final l = L10n.of(context);
    final ctl = ref.read(activeCallProvider.notifier);
    final p = x.participant;
    final call = ref.read(activeCallProvider);
    if (call == null) return;
    // An admin can mute, in a voice channel of a server.
    final room = ref.read(clientProvider)?.room(roomId: call.roomId);
    final canMute = room?.kind == RoomKind.channel && room!.myRole != Role.member;
    final muted = call.call.members.any((m) => m.user == p.user && m.muted);
    final action = await showAppMenu<_TileAction>(context, at, [
      AppMenuItem(_TileAction.volume, x.screen ? l.screenVolume : l.callVolume, icon: AppIcons.voiceChannel),
      if (!x.screen && canMute)
        AppMenuItem(
          _TileAction.mute,
          muted ? l.callUnmuteForAll : l.callMuteForAll,
          icon: muted ? AppIcons.mic : AppIcons.micOff,
        ),
      if (_canPopOut(ref, x)) AppMenuItem(_TileAction.window, l.windowOpenStream, icon: AppIcons.newWindow),
      if (_canPopOut(ref, x)) AppMenuItem(_TileAction.mini, l.windowOpenMini, icon: AppIcons.miniWindow),
      if (!x.screen && p.listening && p.screenOn) AppMenuItem(_TileAction.watch, l.callWatch, icon: AppIcons.play),
      if (p.screenSound && !p.listening && (x.screen || p.soundOnly))
        AppMenuItem(_TileAction.listen, x.screen ? l.callSoundOnly : l.screenListen, icon: AppIcons.headphones),
      if (!x.screen && p.listening) AppMenuItem(_TileAction.unwatch, l.screenUnlisten, icon: AppIcons.headphonesOff),
      if (x.screen && p.watching) AppMenuItem(_TileAction.unwatch, l.callUnwatch, icon: AppIcons.hideOnline),
      if (!x.screen) ...[
        const AppMenuItem.divider(),
        AppMenuItem(_TileAction.person, l.personMore, icon: AppIcons.person),
      ],
    ]);
    if (action == null || !context.mounted) return;
    switch (action) {
      case _TileAction.person:
        await showPersonMenu(context, ref, address: p.user, name: name, at: at, room: room);
      case _TileAction.window:
        _popOut(ref, l, call, x);
      case _TileAction.mini:
        _popOut(ref, l, call, x, mini: true);
      case _TileAction.mute:
        try {
          await ref.read(clientProvider)?.muteInCall(roomId: call.roomId, user: p.user, enabled: !muted);
        } catch (e) {
          if (context.mounted) showError(context, e);
        }
      case _TileAction.listen:
        if (_focus == x.key) setState(() => _focus = null);
        await ctl.watchScreen(p.identity, ScreenWatch.sound);
      case _TileAction.unwatch:
        if (_focus == x.key) setState(() => _focus = null);
        await ctl.watchScreen(p.identity, ScreenWatch.off);
      case _TileAction.volume:
        await showVolumeDialog(context, ref, p.user, name, screen: x.screen);
      case _TileAction.watch:
        setState(() => _focus = 's:${p.identity}');
        await ctl.watchScreen(p.identity, ScreenWatch.full);
    }
  }
}

/// Someone's stream I watch or their camera.
bool _canPopOut(WidgetRef ref, _Tile x) =>
    ref.read(appWindowsProvider.notifier).available &&
    !x.board &&
    !x.participant.local &&
    (x.screen ? x.participant.watching : x.participant.cameraOn);

void _popOut(WidgetRef ref, L10n l, ActiveCall call, _Tile x, {bool mini = false}) {
  final name = call.nameOf(x.participant.identity);
  ref
      .read(appWindowsProvider.notifier)
      .open(
        StreamWindowTarget(x.participant.identity, screen: x.screen),
        x.screen ? l.callScreenOf(name) : name,
        mini: mini,
      );
}

enum _TileAction { person, listen, watch, window, mini, volume, mute, unwatch }

/// The call goes on without me: who is in it and "Join".
class CallJoinView extends ConsumerWidget {
  const CallJoinView({super.key, required this.roomId, this.title, this.call});

  final String roomId;

  /// Name of the voice channel; not needed in chats, where the header has it.
  final String? title;
  final CallInfo? call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final people = {for (final m in call?.members ?? const <CallMemberInfo>[]) m.user: m.name};
    return AppStage(
      height: title == null ? 190 : null,
      child: AppStageMessage(
        title: title,
        top: people.isEmpty
            ? null
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final MapEntry(key: user, value: name) in people.entries)
                    GestureDetector(
                      onSecondaryTapUp: (d) => showPersonMenu(
                        context,
                        ref,
                        address: user,
                        name: name,
                        at: d.globalPosition,
                        room: ref.read(clientProvider)?.room(roomId: roomId),
                      ),
                      child: PersonAvatar(address: user, name: name, size: 40, dot: false),
                    ),
                ],
              ),
        text: people.isEmpty ? l.callNobody : people.values.join(', '),
        action: AppButton(
          label: l.callJoinAction,
          icon: AppIcons.call,
          variant: AppButtonVariant.success,
          onPressed: () => startCall(context, ref, roomId),
        ),
      ),
    );
  }
}
