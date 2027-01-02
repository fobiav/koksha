import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/errors.dart';
import '../../../core/messaging/avatars.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/platform.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/ui/selection_bar.dart' show chatHeaderHeight;
import '../../contacts/ui/person_avatar.dart';
import '../../contacts/ui/person_card.dart';
import '../../contacts/ui/person_menu.dart';
import '../../settings/ui/connection_panel.dart' show linkQualityLabel, linkQualityLevel;
import 'call_actions.dart';
import 'call_buttons.dart';
import 'call_volume.dart';
import 'direct_stream.dart';
import 'draw_layer.dart';
import 'phone_camera_bar.dart';
import 'remote_surface.dart';
import 'stream_lag_panel.dart';
import 'stream_view.dart';
import 'system_windows.dart';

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

/// How the tiles are laid out while there is a picture.
enum _Layout {
  /// One large tile and a strip of the rest.
  large,

  /// Streams and cameras of one size, without people who show nothing.
  sideBySide,

  /// Everyone in tiles of one size, a stream among them.
  grid,
}

/// The call stage: tiles of participants and their streams, controls. Above a
/// chat (`compact`) it has its own height, in a voice channel it takes all the
/// space.
class CallPanel extends ConsumerStatefulWidget {
  const CallPanel({
    super.key,
    required this.call,
    this.compact = true,
    this.maxHeight = double.infinity,
    this.title,
    this.titleStays = false,
  });

  final ActiveCall call;
  final bool compact;

  /// The stage with the title never gets higher, even if stretched: the chat is
  /// below.
  final double maxHeight;

  /// Title of the chat ([chatHeaderHeight]): above the stage, or over the
  /// picture and hiding with the buttons.
  final Widget Function({required bool over})? title;

  /// The title over the picture does not hide (search in it).
  final bool titleStays;

  @override
  ConsumerState<CallPanel> createState() => _CallPanelState();
}

class _CallPanelState extends ConsumerState<CallPanel> with DrawTargetOwner {
  /// The chosen large tile; `null` means it is chosen automatically.
  String? _focus;

  _Layout _layout = _Layout.large;

  /// A tile stays itself wherever it lies: its video does not start anew, and it flies there.
  final _tileKeys = <String, GlobalKey>{};

  /// Runs right after a tile was made large: the second press of a double one must not put it back.
  Timer? _enlarged;

  /// A large tile was just put back: its key and the time for the second press of a double one,
  /// which is for the full screen. The first press does not wait for it.
  String? _shrunk;
  Timer? _shrinking;

  @override
  void dispose() {
    _enlarged?.cancel();
    _shrinking?.cancel();
    super.dispose();
  }

  /// The strip under the large tile is put away.
  bool _stripHidden = false;

  void _enlarge(String key) {
    _enlarged?.cancel();
    _enlarged = Timer(const Duration(milliseconds: 700), () {});
    setState(() {
      _focus = key;
      _layout = _Layout.large;
    });
  }

  void _shrink(String key) {
    if (_enlarged?.isActive ?? false) return;
    _shrinking?.cancel();
    _shrinking = Timer(kDoubleTapTimeout, () => setState(() => _shrunk = null));
    setState(() {
      _shrunk = key;
      _layout = _Layout.grid;
    });
  }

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
      CallPhase.live || CallPhase.ended => null,
    };

    final drawing = ref.watch(drawingProvider);
    final draw = ref.read(drawingProvider.notifier);
    final me = people.where((p) => p.local).firstOrNull;
    final present = [
      if (drawing.boardVisible && me != null) _Tile('board', me, board: true),
      for (final p in people)
        // The viewer turned the picture off: the equalizer at the avatar
        // remains.
        if (p.screenOn && !p.listening) _Tile('s:${p.identity}', p, screen: true),
      for (final p in people) _Tile('c:${p.identity}', p),
    ];
    ref.watch(tileOrderProvider);
    final order = ref.read(tileOrderProvider.notifier);
    final tiles = [
      for (final key in order.apply([for (final x in present) x.key])) present.firstWhere((x) => x.key == key),
    ];
    // With a stream, camera or board one tile is large and the rest form a
    // strip below; with people only it is a grid. The large one: the chosen,
    // else the stream I watch, the board, a camera. The own stream and the ones with "Watch" stay
    // among the others.
    bool video(_Tile x) => x.board || x.screen || x.participant.cameraOn;
    final views = tiles.where(video).toList();
    int rank(_Tile x) => x.board ? 1 : (x.screen ? 0 : 2);
    final sideBySide = _layout == _Layout.sideBySide && views.length > 1;
    final offered = views.where((x) => !x.screen || (x.participant.watching && !x.participant.local));
    final focus = sideBySide || _layout == _Layout.grid
        ? null
        : views.where((x) => x.key == _focus).firstOrNull ??
              (offered.isEmpty ? null : offered.reduce((a, b) => rank(b) < rank(a) ? b : a));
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
    offerDrawTarget(drawTarget);
    // Opened or closed by a hotkey.
    ref.listen(drawingProvider.select((d) => d.boardOpen), (_, open) {
      setState(() {
        _focus = open ? 'board' : null;
        _layout = _Layout.large;
      });
    });
    final ctlState = ref.watch(remoteControlProvider);
    final remote = ref.read(remoteControlProvider.notifier);
    // An expanded stream of someone else that I watch can be controlled.
    final ctlTarget =
        focus != null && focusHere && focus.screen && focus.participant.watching && !focus.participant.local
        ? focus.participant.identity
        : null;
    final controllingHere = ctlTarget != null && ctlState.controlling == ctlTarget;
    // The board in front of me: its button closes it, whoever drew on it.
    final onBoard = focus?.board ?? false;
    final drawingHere = drawTarget != null && drawing.drawingOn == drawTarget && !controllingHere;
    // On a stream one draws without moving it: only the tools lie over it.
    final drawingOver = drawingHere && !onBoard;
    // A picture takes the whole stage; while I draw on the board or control someone's screen, nothing
    // may lie over it.
    final over = focus != null && focusHere && (!drawingHere || drawingOver) && !controllingHere;
    final rec = ref.watch(recordingProvider);
    final recCtl = ref.read(recordingProvider.notifier);
    String names(List<String> ids) => ids.map(call.nameOf).toSet().join(', ');

    final recNotes = [
      if (rec.recording) l.callRecording,
      if (rec.stream != null) l.callRecordingStream,
      if (rec.recorders.isNotEmpty) l.callRecordingBy(names(rec.recorders)),
      if (rec.streamRecorders.isNotEmpty) l.callRecordingStreamBy(names(rec.streamRecorders)),
    ];

    final mutedByAdmin = {
      for (final m in call.call.members)
        if (m.muted) m.user,
    };
    final mini = ref.read(miniCallProvider.notifier);
    final settings = ref.read(settingsProvider.notifier);
    ref.watch(settingsProvider.select((all) => all[ownPreviewSetting.key]));
    final preview = settings.valueOf(ownPreviewSetting);
    bool canPopOut(_Tile x) => _canPopOut(ref, x);
    void popOut(_Tile x) => _popOut(ref, l, call, x);

    void full(_Tile x) =>
        ref.read(fullscreenStreamProvider.notifier).set(StreamWindowTarget(x.participant.identity, screen: x.screen));
    // A press makes a picture large, one more puts it back among the others, a double one opens it on
    // the whole screen, wherever the tiles have flown by then. On a phone a press on the large one
    // shows the buttons, and one of them does this.
    final shrunk = tiles.where((x) => x.key == _shrunk).firstOrNull;
    VoidCallback? choose(_Tile x) => shrunk != null
        ? () {
            _enlarge(shrunk.key);
            full(shrunk);
          }
        : !video(x)
        ? null
        : x.key != focus?.key
        ? () => _enlarge(x.key)
        : isAndroid || drawingHere || controllingHere
        ? null
        : () => _shrink(x.key);

    AppTileTool drawTool() => AppTileTool(
      icon: AppIcons.draw,
      tooltip: drawingHere ? l.callDrawStop : l.callDraw,
      active: drawingHere,
      onPressed: drawTarget == null ? null : () => toggleDrawingOn(context, ref, drawTarget),
    );
    AppTileTool sideTool() => AppTileTool(
      icon: AppIcons.sideBySide,
      tooltip: l.callSideBySide,
      onPressed: () => setState(() => _layout = _Layout.sideBySide),
    );
    AppTileTool gridTool() => AppTileTool(
      icon: AppIcons.tiles,
      tooltip: l.callToGrid,
      onPressed: () => setState(() => _layout = _Layout.grid),
    );
    List<AppTileTool> tools(_Tile x, String name) {
      final p = x.participant;
      // Drawing and control are about the expanded tile.
      final large = x.key == focus?.key;
      final waiting = ctlState.pending == p.identity;
      return [
        if (large && x.screen && drawTarget != null && !controllingHere) drawTool(),
        if (large && x.screen && ownScreen)
          AppTileTool(
            icon: AppIcons.draw,
            tooltip: ref.watch(screenPenProvider) ? l.penStop : l.penStart,
            active: ref.watch(screenPenProvider),
            onPressed: pen.toggle,
          ),
        if (large && ctlTarget != null)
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
          AppTileTool.menu(
            icon: AppIcons.voiceChannel,
            tooltip: x.screen ? l.screenVolume : l.callVolume,
            onMenu: (at) => showVolumeMenu(context, ref, p.user, at),
          ),
        if (canPopOut(x))
          AppTileTool(icon: AppIcons.newWindow, tooltip: l.windowOpenStream, onPressed: () => popOut(x)),
        if (canPopOut(x))
          AppTileTool(
            icon: AppIcons.miniWindow,
            tooltip: l.windowOpenMini,
            onPressed: () => _popOut(ref, l, call, x, mini: true),
          ),
        if (large && views.length > 1) sideTool(),
        if (large) gridTool(),
        if (large && mini.available)
          AppTileTool(icon: AppIcons.miniWindow, tooltip: l.callMini, onPressed: () => mini.set(true)),
        if (x.screen && !p.local && p.screenSound)
          AppTileTool(icon: AppIcons.headphones, tooltip: l.callSoundOnly, onPressed: () => _listen(x)),
        AppTileTool(icon: AppIcons.expand, tooltip: l.callFullscreen, onPressed: () => full(x)),
        if (x.screen && !p.local)
          AppTileTool(
            icon: AppIcons.close,
            tooltip: l.callUnwatch,
            onPressed: () => ctl.watchScreen(p.identity, ScreenWatch.off),
          ),
      ];
    }

    final main = focus;
    final grid = sideBySide
        ? [
            for (final x in tiles)
              if (video(x)) x,
          ]
        : tiles;
    // With a large tile the button is among the ones of that tile.
    final miniCorner = main == null && mini.available;
    // In a call above a chat, people without a camera under the stream only get
    // in the way.
    final strip = [
      for (final x in tiles)
        if (x.key != main?.key && (video(x) || !widget.compact)) x,
    ];

    final flow = ref.watch(streamFlowProvider);
    Widget look(_Tile x) {
      final small = focus != null && x.key != focus.key;
      final edge = over && !small;
      final top = edge && !drawingOver && widget.title != null ? chatHeaderHeight : 0.0;
      if (x.board) {
        return AppVideoTile(
          name: l.callBoard,
          seed: 'board',
          icon: AppIcons.board,
          small: small,
          edge: edge,
          top: top,
          video: CallDrawLayer(board: sharedBoard, interactive: focus?.drawBoard == sharedBoard && !controllingHere),
          onTap: choose(x),
          tools: small
              ? const []
              : [
                  if (focus != null) drawTool(),
                  if (focus != null && views.length > 1) sideTool(),
                  if (focus != null) gridTool(),
                  AppTileTool(
                    icon: AppIcons.expand,
                    tooltip: l.callFullscreen,
                    onPressed: () => ref.read(fullscreenStreamProvider.notifier).set(boardTarget),
                  ),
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
      // Nothing is drawn of the own stream while I do not look at it; drawing on it needs it.
      final mine = x.screen && p.local && isDesktop;
      final hidden = mine && !preview && !(drawingHere && focus?.key == x.key);
      final soundTile = !x.screen && (p.soundOnly || p.listening);
      return AppVideoTile(
        name: x.screen ? l.callScreenOf(name) : name,
        seed: p.user,
        image: ref.watch(personImageProvider(p.user)),
        small: small,
        edge: edge,
        top: top,
        // The own screen on a phone would show itself in itself.
        video: unwatched || hidden || (x.screen && p.local && isAndroid)
            ? null
            : x.screen
            ? Stack(
                fit: StackFit.expand,
                children: [
                  StreamZoom(
                    enabled: focus?.key == x.key && !controllingHere,
                    drawing: drawingHere,
                    strip: strip.isNotEmpty,
                    edge: edge,
                    child:
                        engine?.screenOf(
                          p.identity,
                          over: StreamLayers(
                            identity: p.identity,
                            drawing: focus?.drawBoard == screenBoard(p.identity) && !controllingHere,
                          ),
                        ) ??
                        const SizedBox.shrink(),
                  ),
                  if (ctlState.controlling == p.identity && focus?.key == x.key)
                    RemoteControlSurface(identity: p.identity, aspect: ctlState.aspect),
                ],
              )
            : switch (p.cameraOn ? engine?.videoOf(p.identity) : null) {
                final view? when p.local && isAndroid => PhoneCameraPinch(child: view),
                final view => view,
              },
        around: ring ? (avatar) => ScreenSoundRing(identity: p.identity, child: avatar) : null,
        note: x.screen
            ? (unwatched ? null : _slow(flow[p.identity], mine: p.local, l: l))
            : !soundTile
            ? (mutedByAdmin.contains(p.user) ? l.callMutedByAdmin : null)
            : !p.soundOnly
            ? l.screenVideoOffByMe
            : p.local
            ? l.screenSoundOnlyMine
            : l.screenSoundOnlyOf,
        panel:
            x.screen && !unwatched && focus?.key == x.key && ref.watch(controlTuningProvider.select((t) => t.overlay))
            ? StreamLagPanel(identity: p.identity)
            : null,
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
                  _enlarge(x.key);
                  watchStream(context, ref, p.identity, ScreenWatch.full);
                },
              )
            : hidden && !small
            ? AppTileMessage(
                icon: AppIcons.hideOnline,
                title: l.ownPreviewHidden,
                text: l.ownPreviewHiddenNote,
                action: AppButton(label: l.ownPreviewShow, onPressed: () => settings.set(ownPreviewSetting, true)),
              )
            : null,
        viewers: x.screen ? _viewers(context, ref, l, call, p.identity) : null,
        onTap: choose(x),
        onDoubleTap: isAndroid && focus?.key == x.key && video(x) && !unwatched && !drawingHere && !controllingHere
            ? () => full(x)
            : null,
        // The tools for drawing are in their place.
        tools: small || unwatched || (drawingOver && focus?.key == x.key)
            ? const []
            : [
                if (soundTile && !p.local) ...[
                  if (p.screenOn)
                    AppTileTool(
                      icon: AppIcons.play,
                      tooltip: l.callWatch,
                      onPressed: () {
                        _enlarge('s:${p.identity}');
                        watchStream(context, ref, p.identity, ScreenWatch.full);
                      },
                    ),
                  AppTileTool(
                    icon: p.listening ? AppIcons.headphonesOff : AppIcons.headphones,
                    tooltip: p.listening ? l.screenUnlisten : l.screenListen,
                    onPressed: () =>
                        watchStream(context, ref, p.identity, p.listening ? ScreenWatch.off : ScreenWatch.sound),
                  ),
                ],
                if (mine && !hidden)
                  AppTileTool(
                    icon: AppIcons.hideOnline,
                    tooltip: l.ownPreviewHide,
                    onPressed: () => settings.set(ownPreviewSetting, false),
                  ),
                if (video(x)) ...tools(x, name),
              ],
        // Over a controlled screen the right button is for the other computer.
        onMenu: (p.local && !x.screen) || (controllingHere && focus?.key == x.key)
            ? null
            : (at) => _tileMenu(context, x, name, at, tools: x.screen && !unwatched ? tools(x, name) : const []),
      );
    }

    Widget tile(_Tile x) => AppFlight(
      key: _tileKeys.putIfAbsent(x.key, () => GlobalKey(debugLabel: x.key)),
      child: look(x),
    );

    Widget ask(IconData icon, AppIconTone tone, String text, List<Widget> actions) => Row(
      children: [
        AppIcon(icon, tone: tone, size: 16),
        const AppGap.xs(),
        Expanded(child: AppText(text, maxLines: 2)),
        ...actions,
      ],
    );

    final size = views.isEmpty ? stageHeightProvider : stageScreenHeightProvider;
    final titleHeight = widget.title == null ? 0.0 : chatHeaderHeight;
    final height = min(ref.watch(size), widget.maxHeight - titleHeight);

    final stage = AppStage(
      over: over,
      picture: main == null || !main.screen || (main.participant.local ? !isAndroid : main.participant.watching),
      title: over ? widget.title?.call(over: true) : null,
      titleHeight: titleHeight,
      titleStays: widget.titleStays,
      height: widget.compact ? height + (over ? titleHeight : 0) : null,
      onResize: widget.compact ? (dy) => ref.read(size.notifier).drag(dy, from: height) : null,
      onResizeEnd: ref.read(size.notifier).save,
      notes: [
        if (status != null) AppStageNote(status),
        if (ctlState.controlling case final target?) AppStageNote(l.callControllingHint(call.nameOf(target))),
        for (final n in recNotes) AppStageNote(n, icon: AppIcons.record, danger: true),
      ],
      header: [
        if (ctlState.controlledBy case final by?)
          ask(AppIcons.remoteControl, AppIconTone.warning, l.callControlledBy(call.nameOf(by)), [
            AppButton(label: l.callControlRevoke, variant: AppButtonVariant.danger, onPressed: remote.revoke),
          ]),
        if (ctlState.systemAsk case final asked? when ctlState.controlledBy != null)
          ask(
            AppIcons.systemWindows,
            AppIconTone.warning,
            l.controlSystemAsk(call.nameOf(ctlState.controlledBy!), systemWindowName(asked.kind, l)),
            [Flexible(child: AppButtons(end: true, children: systemAskButtons(l, remote, asked)))],
          ),
        for (final who in ctlState.requests)
          ask(AppIcons.remoteControl, AppIconTone.warning, l.callControlAsk(call.nameOf(who)), [
            AppButton(label: l.callControlDeny, variant: AppButtonVariant.ghost, onPressed: () => remote.deny(who)),
            const AppGap.xs(),
            AppButton(label: l.callControlAllow, variant: AppButtonVariant.primary, onPressed: () => remote.allow(who)),
          ]),
        for (final r in rec.requests)
          ask(
            AppIcons.record,
            AppIconTone.danger,
            r.voice ? l.callRecordAskVoice(call.nameOf(r.identity)) : l.callRecordAsk(call.nameOf(r.identity)),
            [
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
            ],
          ),
      ],
      panel: drawingOver ? CallDrawToolbar(board: drawTarget, top: true) : null,
      above: drawingHere
          ? CallDrawToolbar(board: drawTarget)
          : isAndroid && call.cameraOn
          ? const PhoneCameraBar()
          : null,
      buttons: [
        CallMicButton(call: call),
        AppRoundButton(
          icon: deafened ? AppIcons.headphonesOff : AppIcons.headphones,
          tooltip: deafened ? l.callSoundOn : l.callSoundOff,
          tone: deafened ? AppRoundTone.active : AppRoundTone.normal,
          onPressed: self.toggleDeafen,
        ),
        CallCameraButton(call: call),
        if (isDesktop || isAndroid) CallScreenButton(call: call),
        AppRoundButton(
          icon: AppIcons.board,
          tooltip: onBoard ? l.callBoardClose : l.callBoardOpen,
          tone: onBoard ? AppRoundTone.success : AppRoundTone.normal,
          onPressed: () {
            draw.openBoard(!onBoard);
            setState(() {
              _focus = onBoard ? null : 'board';
              _layout = _Layout.large;
            });
          },
        ),
        if (recCtl.supported) CallRecordButton(call: call),
        if (ref.watch(callExtensionButtonsProvider).isNotEmpty) const CallExtensionsButton(),
        AppRoundButton(icon: AppIcons.callEnd, tooltip: l.callHangUp, tone: AppRoundTone.danger, onPressed: ctl.leave),
      ],
      corner: miniCorner
          ? AppStageCorner(icon: AppIcons.miniWindow, tooltip: l.callMini, onPressed: () => mini.set(true))
          : null,
      buttonsBottom: strip.isEmpty || _stripHidden ? 0 : AppStageFocus.stripHeight,
      child: AppFlightArea(
        child: main == null
            ? AppStageGrid(
                corner: miniCorner,
                maxWidth: views.isEmpty ? 480 : double.infinity,
                onSwap: (one, other) => order.swap([for (final x in grid) x.key], one, other),
                children: [for (final x in grid) tile(x)],
              )
            : AppStageFocus(
                edge: over,
                main: tile(main),
                strip: [for (final x in strip) tile(x)],
                stripHidden: _stripHidden,
                stripTooltip: _stripHidden ? l.callStripShow : l.callStripHide,
                onStrip: () => setState(() => _stripHidden = !_stripHidden),
              ),
      ),
    );
    return Column(
      mainAxisSize: widget.compact ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!over) ?widget.title?.call(over: false),
        // The same place in the tree with and without the title: the video does
        // not start anew.
        if (widget.compact)
          KeyedSubtree(key: const ValueKey('stage'), child: stage)
        else
          Expanded(key: const ValueKey('stage'), child: stage),
      ],
    );
  }

  /// Leaves only the sound of a stream.
  Future<void> _listen(_Tile x) {
    if (_focus == x.key) setState(() => _focus = null);
    return ref.read(activeCallProvider.notifier).watchScreen(x.participant.identity, ScreenWatch.sound);
  }

  /// Menu of a tile. For a stream, everything its corner buttons ([tools]) do; for a person, the
  /// volume and their profile.
  Future<void> _tileMenu(
    BuildContext context,
    _Tile x,
    String name,
    Offset at, {
    required List<AppTileTool> tools,
  }) async {
    final l = L10n.of(context);
    final ctl = ref.read(activeCallProvider.notifier);
    final p = x.participant;
    final call = ref.read(activeCallProvider);
    if (call == null) return;
    // An admin can mute, in a voice channel of a server.
    final room = ref.read(clientProvider)?.room(roomId: call.roomId);
    final canMute = room?.kind == RoomKind.channel && room!.myRole != Role.member;
    final muted = call.call.members.any((m) => m.user == p.user && m.muted);
    final action = await showAppMenu<Object>(context, at, [
      if (!p.local) ...volumeItems(ref, l, p.user),
      for (final t in tools)
        if (t.onPressed != null) AppMenuItem(t, t.tooltip, icon: t.icon),
      if (x.screen && p.local) AppMenuItem(_TileAction.perm, l.drawPerm, icon: AppIcons.group),
      if (!x.screen && canMute)
        AppMenuItem(
          _TileAction.mute,
          muted ? l.callUnmuteForAll : l.callMuteForAll,
          icon: muted ? AppIcons.mic : AppIcons.micOff,
        ),
      if (tools.isEmpty && _canPopOut(ref, x))
        AppMenuItem(_TileAction.window, l.windowOpenStream, icon: AppIcons.newWindow),
      if (tools.isEmpty && _canPopOut(ref, x))
        AppMenuItem(_TileAction.mini, l.windowOpenMini, icon: AppIcons.miniWindow),
      if (!x.screen && p.listening && p.screenOn) AppMenuItem(_TileAction.watch, l.callWatch, icon: AppIcons.play),
      if (tools.isEmpty && !p.local && p.screenSound && !p.listening && (x.screen || p.soundOnly))
        AppMenuItem(_TileAction.listen, x.screen ? l.callSoundOnly : l.screenListen, icon: AppIcons.headphones),
      if (!x.screen && p.listening) AppMenuItem(_TileAction.unwatch, l.screenUnlisten, icon: AppIcons.headphonesOff),
      if (!x.screen) ...[
        const AppMenuItem.divider(),
        AppMenuItem(_TileAction.person, l.personCardTitle, icon: AppIcons.person),
      ],
    ]);
    if (action == null || !context.mounted) return;
    switch (action) {
      case final AppTileTool t:
        t.onPressed?.call();
      case _TileAction.person:
        await showPersonCard(context, ref, p.user);
      case _TileAction.perm:
        await showDrawPermDialog(context);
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
        await _listen(x);
      case _TileAction.unwatch:
        if (_focus == x.key) setState(() => _focus = null);
        await ctl.watchScreen(p.identity, ScreenWatch.off);
      case _TileAction.watch:
        _enlarge('s:${p.identity}');
        if (context.mounted) await watchStream(context, ref, p.identity, ScreenWatch.full);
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

/// Who watches the stream of [sharer]: all see it. Nobody: nothing to show.
AppTileViewers? _viewers(BuildContext context, WidgetRef ref, L10n l, ActiveCall call, String sharer) {
  final who = ref.watch(viewersOfProvider(sharer));
  if (who.isEmpty) return null;
  return AppTileViewers(
    count: who.length,
    tooltip: l.callViewers,
    onMenu: (at) async {
      final person = await showAppMenu<String>(context, at, [
        for (final id in who)
          AppMenuItem(id, call.participants.any((p) => p.local && p.identity == id) ? l.callYou : call.nameOf(id)),
      ], header: AppText.muted(l.callViewers));
      if (person != null && context.mounted) await showPersonCard(context, ref, person.split('|').first);
    },
  );
}

enum _TileAction { person, perm, listen, watch, window, mini, mute, unwatch }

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
                    AppMenuArea(
                      onMenu: (at) => showPersonMenu(
                        context,
                        ref,
                        address: user,
                        name: name,
                        at: at,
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

/// The note on a stream that is not smooth: on whose side it is.
String? _slow(FlowTrouble? why, {required bool mine, required L10n l}) => switch (why) {
  null => null,
  FlowTrouble.mine => l.streamSlowMine,
  FlowTrouble.sharer => mine ? l.streamSlowMine : l.streamSlowSharer,
  FlowTrouble.computer => mine ? l.streamSlowMyComputer : l.streamSlowComputer,
  FlowTrouble.viewer => l.streamSlowViewer,
  FlowTrouble.server => l.streamSlowServer,
};
