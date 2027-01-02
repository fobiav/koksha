import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/format.dart';
import '../../../core/messaging/members.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/presence.dart';
import '../../../core/notifications/notifications.dart';
import '../../../core/windows/file_drop.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../calls/ui/call_actions.dart';
import '../../calls/ui/call_panel.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../contacts/ui/person_card.dart';
import '../../spaces/state/members_panel.dart';
import '../state/chat_search.dart';
import '../state/chats_state.dart';
import '../state/video_notes.dart';
import 'add_people.dart';
import 'chat_feel.dart';
import 'chat_search.dart';
import 'composer.dart';
import 'dialogs.dart';
import 'message_tile.dart';
import 'pins.dart';
import 'playback_bar.dart';
import 'room_list.dart';
import 'selection_bar.dart';
import 'shared_media.dart';
import 'texts.dart';
import 'video_note_stage.dart';

/// The open chat: header, timeline, message field.
class ChatView extends ConsumerStatefulWidget {
  const ChatView({super.key, required this.roomId, this.solo = false});

  final String roomId;

  /// In a separate window: without the back button and the call (it is in the
  /// main window), with an "always on top" button.
  final bool solo;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

/// How many pages of history to go through looking for a message.
const _jumpPages = 400;

/// How many screens to go at once towards a message far away.
const _jumpScreens = 10;

/// How much space stays for the chat under a call (rows and the message field),
/// and the smallest height of a call.
const _chatMin = 240.0;
const _stageMin = 160.0;

class _ChatViewState extends ConsumerState<ChatView> {
  final _scroll = ScrollController();
  String? _readUpTo;
  bool _seen = false;

  /// The first unread message at the moment the chat was opened: the "New
  /// messages" line goes before it. `''` means looked for and not found.
  String? _firstNew;
  bool _far = false;

  void _findFirstNew(RoomItem? room, List<TimelineItem> items) {
    if (_firstNew != null || room == null) return;
    final theirs = [
      for (final i in items)
        if (!i.mine && i.state == SendState.sent) i,
    ];
    _firstNew = room.unread > 0 && room.unread <= theirs.length ? theirs[theirs.length - room.unread].id : '';
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    final far = _scroll.position.pixels > 300;
    if (far != _far) setState(() => _far = far);
    // The timeline is reversed: its "top" is the end of the scroll.
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) {
      ref.read(timelineProvider(widget.roomId).notifier).loadMore();
    }
  }

  ({String id, GlobalKey key})? _marked;

  /// The row farthest from the bottom that has been built since the jump began.
  int _reached = 0;

  /// The search stays the same field when the header moves over a stream and back.
  final _searchKey = GlobalKey();

  /// So does the stage when the call is expanded: the large tile stays.
  final _callKey = GlobalKey();

  /// Show a message: load the timeline up to it, scroll and highlight.
  Future<void> _jumpTo(String id) async {
    final l = L10n.of(context);
    final timeline = timelineProvider(widget.roomId);
    int find() => ref.read(timeline).value?.items.indexWhere((i) => i.id == id) ?? -1;
    for (var page = 0; find() < 0 && page < _jumpPages; page++) {
      final before = ref.read(timeline).value;
      if (before == null || !before.hasMore) break;
      await ref.read(timeline.notifier).loadMore();
      if (!mounted) return;
      if (ref.read(timeline).value?.items.length == before.items.length) break;
    }
    if (find() < 0) {
      showAppToast(context, l.jumpNotFound);
      return;
    }
    final key = GlobalKey();
    setState(() => _marked = (id: id, key: key));
    await WidgetsBinding.instance.endOfFrame;
    // Row heights are unknown in advance. From the bottom, so there is one
    // direction: by several screens until the row has been passed, then back
    // screen by screen until it appears.
    if (key.currentContext == null && _scroll.hasClients) _scroll.jumpTo(0);
    await WidgetsBinding.instance.endOfFrame;
    // The way down built rows too.
    _reached = 0;
    bool lost() => mounted && key.currentContext == null && _scroll.hasClients;
    int row() => (ref.read(timeline).value?.items.length ?? 0) - 1 - find();
    while (lost() && _reached < row()) {
      final p = _scroll.position;
      if (p.pixels >= p.maxScrollExtent) break;
      _scroll.jumpTo(math.min(p.maxScrollExtent, p.pixels + p.viewportDimension * _jumpScreens));
      await WidgetsBinding.instance.endOfFrame;
    }
    while (lost() && _scroll.position.pixels > 0) {
      final p = _scroll.position;
      _scroll.jumpTo(math.max(0, p.pixels - p.viewportDimension));
      await WidgetsBinding.instance.endOfFrame;
    }
    final at = key.currentContext;
    if (at != null && at.mounted) {
      await Scrollable.ensureVisible(at, alignment: 0.5, duration: const Duration(milliseconds: 180));
    }
  }

  /// Marks the last event as read if the chat has unread ones.
  void _markRead(RoomItem? room, List<TimelineItem> items) {
    final last = items.where((i) => i.state == SendState.sent).lastOrNull;
    if (ref.read(peekRoomProvider) == widget.roomId) return;
    if (!widget.solo && ref.read(untouchedRoomProvider) == widget.roomId) return;
    if (room == null || room.unread == 0 || last == null || last.id == _readUpTo) return;
    _readUpTo = last.id;
    ref.read(clientProvider)?.markRead(roomId: widget.roomId, eventId: last.id).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final rooms = ref.watch(roomsProvider);
    final room =
        rooms.where((r) => r.roomId == widget.roomId).firstOrNull ??
        // Channels are not in the chat list.
        ref.watch(clientProvider)?.room(roomId: widget.roomId);
    listenChatFeel(context, ref, room, widget.roomId);
    final timeline = ref.watch(timelineProvider(widget.roomId));
    final typing = ref.watch(typingProvider(widget.roomId));
    final solo = widget.solo;
    final narrow = !solo && MediaQuery.sizeOf(context).width < 720;
    final active = ref.watch(activeCallProvider);
    final ongoing = ref.watch(knownCallsProvider)[widget.roomId];
    final peer = room?.kind == RoomKind.dm ? room?.peer : null;
    final peerPresence = peer == null ? null : ref.watch(presenceProvider(peer));

    // Read means only what the person sees: the window with the chat is
    // focused.
    final seen = solo
        ? ref.watch(activeWindowProvider) == ChatWindowTarget(widget.roomId)
        : ref.watch(mainWindowActiveProvider) && !ref.watch(chatCoveredProvider(widget.roomId));

    // Back at the chat: whatever was missed meanwhile is read now.
    if (seen && !_seen && timeline.hasValue) ref.read(timelineProvider(widget.roomId).notifier).reload().ignore();
    _seen = seen;

    if (timeline case AsyncData(:final value) when seen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _markRead(room, value.items));
    }

    if (timeline case AsyncData(:final value)) _findFirstNew(room, value.items);
    final peek = !solo && ref.watch(peekRoomProvider) == widget.roomId;
    // A chat opened by a found message has the request before it has the timeline.
    if (ref.watch(jumpProvider(widget.roomId)) != null && timeline.hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final id = mounted ? ref.read(jumpProvider(widget.roomId)) : null;
        if (id == null) return;
        ref.read(jumpProvider(widget.roomId).notifier).done();
        if (ref.read(untouchedRoomProvider) == widget.roomId) ref.read(untouchedRoomProvider.notifier).touch();
        final newest = ref.read(timelineProvider(widget.roomId)).value?.items.lastOrNull?.id;
        if (id != JumpTarget.newest) {
          _jumpTo(id);
        } else if (newest != null) {
          _jumpTo(newest);
        }
      });
    }
    final channel = room?.kind == RoomKind.channel;
    final parentId = room?.channel?.parent;
    final parentTitle = parentId == null ? null : ref.watch(clientProvider)?.room(roomId: parentId)?.title;

    // How many group members are online now, besides me.
    final groupOnline = room?.kind != RoomKind.group
        ? 0
        : (ref.watch(membersProvider(widget.roomId)).value ?? const <MemberItem>[])
              .map((m) => ref.watch(presenceProvider(m.address)))
              .where((p) => p != null && p.activity != PresenceActivity.offline)
              .length;
    final peerBirthday = peer == null ? null : ref.watch(personProvider(peer)).value?.birthday;
    final title = room == null ? '' : roomTitle(room, l);
    final subtitle = room == null
        ? ''
        : typing.isNotEmpty
        ? typingText(typing, room, l, (a) => _nameOf(a, timeline.value?.items ?? const []))
        : switch (room.kind) {
            RoomKind.channel when parentTitle != null => parentTitle,
            RoomKind.group when groupOnline > 0 => l.membersCountOnline(l.membersCount(room.memberCount), groupOnline),
            RoomKind.group || RoomKind.space || RoomKind.channel => l.membersCount(room.memberCount),
            RoomKind.dm when room.peerDeleted => '',
            RoomKind.dm => presenceText(peerPresence, l) ?? room.peer ?? '',
            RoomKind.saved => l.chatSavedHint,
          };

    final voice = channel && room?.channel?.voice == true;
    final chatOpen = ref.watch(voiceChatProvider);
    final inCall = active != null && active.roomId == widget.roomId;
    // On a phone and in the compact window a call takes the whole screen until the chat is opened.
    final phoneCall = (t.touch || narrow) && inCall && !voice;
    // The compact window shows either the call or the chat, and has the call in a line below.
    final apart = narrow && !t.touch && chatOpen && (voice || inCall);
    // On a computer it can be expanded: the same stage as of a voice channel.
    final canExpand = !solo && !t.touch && !narrow && inCall && !voice;
    final expanded = canExpand && ref.watch(expandedCallProvider);
    final selecting = ref.watch(messageSelectionProvider(widget.roomId).select((s) => s.isNotEmpty));
    // A call above the messages: the bar goes under it, next to them.
    final underCall = !solo && !apart && (voice || inCall || ongoing != null);
    // Rebuilt after the first press: the messages are read then.
    final untouched = !solo && ref.watch(untouchedRoomProvider) == widget.roomId;
    final chat = Listener(
      onPointerDown: untouched ? (_) => ref.read(untouchedRoomProvider.notifier).touch() : null,
      child: _chat(context, room, timeline, selectionBar: selecting && underCall),
    );
    final searching = ref.watch(chatSearchProvider(widget.roomId).select((s) => s != null));
    ref.listen(chatSearchProvider(widget.roomId).select((s) => s?.asked), (_, asked) {
      // The chat is hidden by the call: it must be seen.
      if (asked != null && !solo && (voice || phoneCall || expanded) && !ref.read(voiceChatProvider)) {
        ref.read(voiceChatProvider.notifier).toggle();
      }
    });
    final hasMedia = room?.kind == RoomKind.saved || channel;

    final search = room == null ? null : ChatSearchBar(key: _searchKey, room: room);
    // The picture and the name are one button.
    final nameBlock = Align(
      alignment: Alignment.centerLeft,
      child: AppHover(
        borderRadius: BorderRadius.circular(t.radii.m),
        onTap: peer != null && !room!.peerDeleted
            ? () => showPersonCard(context, ref, peer)
            : room?.kind == RoomKind.group
            ? () => showMembersDialog(context, ref, room!)
            : hasMedia
            ? () => showRoomMediaDialog(context, ref, room!)
            : null,
        child: Container(
          // Two lines of large text need more.
          constraints: BoxConstraints(minHeight: t.sizes.tool),
          padding: EdgeInsets.symmetric(horizontal: t.space.s),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (room != null) ...[
                if (channel)
                  AppIcon(
                    room.channel?.voice == true ? AppIcons.voiceChannel : AppIcons.channel,
                    tone: AppIconTone.muted,
                  )
                else
                  RoomAvatar(room: room, title: title, size: t.touch ? 40 : 32),
                const AppGap.s(),
              ],
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.heading(nameWithBirthday(title, peerBirthday, l), maxLines: 1),
                    if (subtitle.isNotEmpty) AppText.caption(subtitle, maxLines: 1),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    Widget header({bool over = false}) => LayoutBuilder(
      builder: (context, box) {
        final roomy = box.maxWidth >= 760;
        return Container(
          height: chatHeaderHeight,
          padding: EdgeInsets.symmetric(horizontal: t.touch ? t.space.xs : t.space.s),
          decoration: over
              ? null
              : BoxDecoration(
                  color: t.colors.header,
                  border: Border(bottom: BorderSide(color: t.colors.border)),
                ),
          child: Row(
            children: [
              if (narrow) ...[
                AppBackButton(tooltip: l.back, onPressed: () => ref.read(selectedRoomProvider.notifier).select(null)),
                const AppGap.xs(),
              ],
              if (!searching || roomy) ...[Expanded(child: nameBlock), const AppGap.xs()],
              if (peek) ...[
                const AppGap.s(),
                AppModeChip(
                  icon: AppIcons.hideOnline,
                  label: l.peekChip,
                  tooltip: l.peekHint,
                  onTap: ref.read(peekRoomProvider.notifier).stop,
                ),
              ],
              if (room != null && searching)
                // Unfolds where its button was; in a narrow header it takes the place of
                // the name and the buttons.
                roomy ? SizedBox(width: math.min(520, box.maxWidth * 0.55), child: search) : Expanded(child: search!)
              else if (room != null) ...[
                t.touch ? const AppGap.xs() : const AppGap.s(),
                AppIconButton(
                  icon: searchAction.icon,
                  tooltip: searchAction.label(l),
                  onPressed: ref.read(chatSearchProvider(widget.roomId).notifier).open,
                ),
              ],
              if (!searching || roomy) ...[
                if (solo) ...[const AppGap.s(), _OnTopButton(target: ChatWindowTarget(widget.roomId))],
                if (!solo && !channel && room != null && room.kind != RoomKind.saved && canWrite(room) && !inCall) ...[
                  t.touch ? const AppGap.xs() : const AppGap.s(),
                  AppIconButton(
                    icon: AppIcons.call,
                    tooltip: ongoing != null ? l.callJoin : l.callStart,
                    active: ongoing != null,
                    onPressed: () => callRoom(context, ref, room),
                  ),
                ],
                if (!solo && room != null && canAddPeople(room)) ...[
                  t.touch ? const AppGap.xs() : const AppGap.s(),
                  AppIconButton(
                    icon: AppIcons.personAdd,
                    tooltip: l.peopleAdd,
                    onPressed: () => showAddPeopleDialog(context, ref, room),
                  ),
                ],
                if (room != null && !channel && room.kind != RoomKind.saved) ...[
                  t.touch ? const AppGap.xs() : const AppGap.s(),
                  Builder(
                    builder: (bctx) => AppIconButton(
                      icon: AppIcons.more,
                      tooltip: l.chatMore,
                      onPressed: () {
                        final box = bctx.findRenderObject()! as RenderBox;
                        showRoomMenu(
                          context,
                          ref,
                          room,
                          box.localToGlobal(box.size.bottomLeft(Offset.zero)),
                          info: true,
                        );
                      },
                    ),
                  ),
                ],
                if (canExpand) ...[
                  const AppGap.s(),
                  AppIconButton(
                    icon: expanded ? AppIcons.callCollapse : AppIcons.callExpand,
                    tooltip: expanded ? l.callCollapse : l.callExpand,
                    onPressed: ref.read(expandedCallProvider.notifier).toggle,
                  ),
                ],
                if ((voice || phoneCall || expanded) && !solo) ...[
                  t.touch ? const AppGap.xs() : const AppGap.s(),
                  AppBadged(
                    count: chatOpen ? 0 : room?.unread ?? 0,
                    child: AppIconButton(
                      icon: AppIcons.chat,
                      tooltip: chatOpen
                          ? l.voiceChatHide
                          : voice
                          ? l.voiceChatShow
                          : l.callChatShow,
                      active: chatOpen,
                      onPressed: ref.read(voiceChatProvider.notifier).toggle,
                    ),
                  ),
                ],
                if (channel && !solo) ...[
                  t.touch ? const AppGap.xs() : const AppGap.s(),
                  AppIconButton(
                    icon: AppIcons.group,
                    tooltip: l.membersTitle,
                    active: ref.watch(membersPanelProvider).shown(roomy: membersRoomy(context)),
                    onPressed: () => ref.read(membersPanelProvider.notifier).toggle(roomy: membersRoomy(context)),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );

    // In a call the title belongs to the stage: it hides over a stream.
    final onStage = !solo && inCall && !apart;
    final view = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (room != null && selecting && !underCall) SelectionBar(room: room) else if (!onStage) header(),
        if (!solo) const PlaybackBar(),
        Expanded(
          child: apart
              ? AppChatBackground(child: chat)
              : (voice || expanded || phoneCall && !chatOpen) && !solo
              ? _VoiceSplit(
                  stage: inCall
                      ? CallPanel(key: _callKey, call: active, compact: false, title: header, titleStays: searching)
                      : CallJoinView(roomId: widget.roomId, title: title, call: ongoing),
                  chat: chatOpen ? AppChatBackground(child: chat) : null,
                )
              // The background lies under the whole area at once: the call
              // height does not move it.
              : AppChatBackground(
                  child: LayoutBuilder(
                    builder: (context, box) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!solo && inCall)
                          CallPanel(
                            key: _callKey,
                            call: active,
                            title: header,
                            titleStays: searching,
                            maxHeight: math.max(_stageMin + chatHeaderHeight, box.maxHeight - _chatMin),
                          )
                        else if (!solo && ongoing != null)
                          CallJoinView(roomId: widget.roomId, call: ongoing),
                        Expanded(child: chat),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        _keys(view, selecting: selecting, searching: searching),
        if (ref.watch(videoNoteDraftProvider(widget.roomId).select((d) => d.open)))
          VideoNoteStage(roomId: widget.roomId),
      ],
    );
  }

  /// Wherever the cursor is: the search opens here, Esc cancels message
  /// selection, then closes the search.
  Widget _keys(Widget child, {required bool selecting, required bool searching}) => CallbackShortcuts(
    bindings: {
      searchAction.shortcut!: () => ref.read(chatSearchProvider(widget.roomId).notifier).open(),
      if (selecting || searching)
        const SingleActivator(LogicalKeyboardKey.escape): selecting
            ? ref.read(messageSelectionProvider(widget.roomId).notifier).clear
            : ref.read(chatSearchProvider(widget.roomId).notifier).close,
    },
    child: child,
  );

  /// Timeline and message field. [selectionBar] lies over the top of the
  /// timeline so that the messages do not move.
  Widget _chat(BuildContext context, RoomItem? room, AsyncValue<TimelineState> timeline, {required bool selectionBar}) {
    final l = L10n.of(context);
    return FileDropArea(
      hint: l.dropHint,
      onFiles: room == null ? null : ref.read(droppedFilesProvider(widget.roomId).notifier).add,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChatSearchFilters(roomId: widget.roomId),
          if (room != null) PinBar(room: room),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                switch (timeline) {
                  AsyncData(:final value) => _Timeline(
                    items: value.items,
                    loadingMore: value.loadingMore,
                    atStart: !value.hasMore,
                    closed: value.closed,
                    room: room,
                    firstNew: _firstNew,
                    controller: _scroll,
                    marked: _marked,
                    onRow: (i) => _reached = math.max(_reached, i),
                  ),
                  AsyncError() => Center(child: AppText.muted(l.timelineError)),
                  _ => const Center(child: AppSpinner()),
                },
                ChatSearchResults(roomId: widget.roomId),
                if (room != null && selectionBar)
                  Positioned(left: 0, right: 0, top: 0, child: SelectionBar(room: room)),
                if (_far)
                  Positioned(
                    right: 18,
                    bottom: 10,
                    child: AppFloatingButton(
                      icon: AppIcons.chevronDown,
                      tooltip: l.timelineToBottom,
                      count: room?.unread ?? 0,
                      onPressed: () =>
                          _scroll.animateTo(0, duration: const Duration(milliseconds: 220), curve: Curves.easeOut),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (room != null) canWrite(room) ? Composer(room: room) : _ReadOnlyNote(room: room),
        ],
      ),
    );
  }

  String _nameOf(String address, List<TimelineItem> items) =>
      items.where((i) => i.sender == address).firstOrNull?.senderName ?? address.split('@').first;
}

/// Instead of the message field in a chat kept from the previous address or
/// with a deleted account.
class _ReadOnlyNote extends StatelessWidget {
  const _ReadOnlyNote({required this.room});

  final RoomItem room;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
    child: AppText.muted(
      room.archived ? L10n.of(context).chatArchived : L10n.of(context).chatPeerDeleted,
      align: TextAlign.center,
    ),
  );
}

/// A voice channel: the stage and, if open, its chat on the right (at the
/// bottom in a narrow window).
class _VoiceSplit extends StatelessWidget {
  const _VoiceSplit({required this.stage, this.chat});

  final Widget stage;
  final Widget? chat;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth > 700;
      return Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: stage),
          if (chat case final c?)
            wide ? SizedBox(width: math.min(360, box.maxWidth * 0.45), child: c) : Expanded(child: c),
        ],
      );
    },
  );
}

/// "Always on top" in the header of a separate chat window.
class _OnTopButton extends ConsumerWidget {
  const _OnTopButton({required this.target});

  final ChatWindowTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final on = ref.watch(appWindowsProvider).any((o) => o.target == target && o.onTop);
    return AppIconButton(
      icon: AppIcons.pin,
      tooltip: on ? l.windowOnTopOff : l.windowOnTop,
      active: on,
      onPressed: () => ref.read(appWindowsProvider.notifier).setOnTop(target, !on),
    );
  }
}

/// The timeline from the bottom up: days, "New messages", bundles of messages.
class _Timeline extends ConsumerWidget {
  const _Timeline({
    required this.items,
    required this.loadingMore,
    required this.atStart,
    required this.closed,
    required this.room,
    required this.firstNew,
    required this.controller,
    required this.marked,
    required this.onRow,
  });

  final List<TimelineItem> items;

  /// The message jumped to: highlighted for a second.
  final ({String id, GlobalKey key})? marked;
  final bool loadingMore;

  /// Everything from the very beginning is loaded.
  final bool atStart;

  /// Something earlier waits for its keys.
  final bool closed;
  final RoomItem? room;
  final String? firstNew;
  final ScrollController controller;

  /// A row, counted from the bottom, is being built.
  final ValueChanged<int> onRow;

  /// How many rows to place "from the top": a short chat starts at the top, a
  /// long one sits at the bottom by itself.
  static const _short = 60;

  /// Whether two neighbouring messages are in one bundle.
  bool _joined(TimelineItem? a, TimelineItem? b) =>
      a != null &&
      b != null &&
      a.sender == b.sender &&
      !isServiceItem(a) &&
      !isServiceItem(b) &&
      b.id != firstNew &&
      b.ts - a.ts <= 5 * 60 * 1000 &&
      sameDay(a.ts, b.ts);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l = L10n.of(context);
    final channel = room?.kind == RoomKind.channel;
    final intro = atStart && closed
        ? Padding(
            padding: EdgeInsets.all(t.space.m),
            child: AppText.muted(l.timelineClosed, align: TextAlign.center),
          )
        : channel && atStart
        ? AppChannelIntro(
            icon: room!.channel?.voice == true ? AppIcons.voiceChannel : AppIcons.channel,
            title: l.channelWelcome(room!.title),
            text: l.channelWelcomeText,
          )
        : null;
    if (items.isEmpty && intro == null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(t.space.xl),
          child: AppText.muted(l.timelineEmpty, align: TextAlign.center),
        ),
      );
    }
    final head = loadingMore || intro != null;
    final rows = {for (final (i, item) in items.indexed) item.id: items.length - 1 - i};
    final list = ListView.builder(
      controller: controller,
      // A new message shifts the numbers of all rows: they are found by key and
      // moved, otherwise every row would be built anew.
      findChildIndexCallback: (key) => rows[(key as ValueKey<String>).value],
      reverse: true,
      shrinkWrap: items.length < _short,
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      itemCount: items.length + (head ? 1 : 0),
      itemBuilder: (context, i) {
        onRow(i);
        if (i == items.length) {
          return loadingMore
              ? Padding(
                  padding: EdgeInsets.all(t.space.m),
                  child: const Center(child: AppSpinner()),
                )
              : intro;
        }
        final idx = items.length - 1 - i;
        final item = items[idx];
        final prev = idx > 0 ? items[idx - 1] : null;
        final next = idx + 1 < items.length ? items[idx + 1] : null;
        final tile = AppDragItem(
          id: item.id,
          child: MessageTile(item: item, room: room, first: !_joined(prev, item), last: !_joined(item, next)),
        );
        final at = marked?.id == item.id ? marked : null;
        final shown = at == null ? tile : AppFlash(key: at.key, child: tile);
        final newDay = prev == null ? atStart : !sameDay(prev.ts, item.ts);
        final row = ValueKey(item.id);
        if (!newDay && item.id != firstNew) return KeyedSubtree(key: row, child: shown);
        return Column(
          key: row,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (newDay) AppSeparator(formatDay(item.ts, l)),
            if (item.id == firstNew) AppSeparator(l.timelineNew, alert: true),
            shown,
          ],
        );
      },
    );
    final roomId = room?.roomId ?? '';
    return AppDragSelect(
      ids: [
        for (final i in items)
          if (i.state == SendState.sent && !isServiceItem(i)) i.id,
      ],
      selected: ref.watch(messageSelectionProvider(roomId)),
      onChanged: ref.read(messageSelectionProvider(roomId).notifier).set,
      controller: controller,
      child: AppListHeight(
        child: Align(alignment: Alignment.topCenter, child: list),
      ),
    );
  }
}
