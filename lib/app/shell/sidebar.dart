import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/accounts/accounts.dart';
import '../../core/accounts/profile.dart';
import '../../core/calls/calls.dart';
import '../../core/format.dart';
import '../../core/messaging/messaging.dart';
import '../../core/messaging/presence.dart';
import '../../core/platform.dart';
import '../../core/settings/setting.dart';
import '../../core/settings/settings_request.dart';
import '../../features/calls/ui/call_actions.dart';
import '../../features/calls/ui/camera_dialog.dart';
import '../../features/calls/ui/code_dialog.dart';
import '../../features/calls/ui/screen_picker.dart';
import '../../features/chats/state/chat_search.dart';
import '../../features/chats/state/chats_state.dart';
import '../../features/chats/state/global_search.dart';
import '../../features/chats/state/search_scope.dart';
import '../../features/chats/ui/chat_search.dart';
import '../../features/chats/ui/dialogs.dart';
import '../../features/chats/ui/playback_bar.dart';
import '../../features/chats/ui/room_list.dart';
import '../../features/chats/ui/search_scope.dart';
import '../../features/chats/ui/texts.dart';
import '../../features/contacts/state/contacts_state.dart';
import '../../features/contacts/ui/person_avatar.dart';
import '../../features/contacts/ui/person_card.dart';
import '../../features/contacts/ui/person_menu.dart';
import '../../features/contacts/ui/status_menu.dart';
import '../../features/extensions/ui/chat_parts.dart';
import '../../features/security/ui/outage_banner.dart';
import '../../features/spaces/state/spaces_state.dart';
import '../../features/spaces/ui/spaces_tab.dart';
import '../../features/update/ui/update_views.dart';
import '../../l10n/l10n.dart';
import '../../ui/kit/kit.dart';
import '../../ui/theme/tokens.dart';
import '../navigation.dart';
import 'side_menu.dart';
import 'sidebar_fold.dart';

/// Side panel: the ☰ menu, search, "new chat", the "Chats" and "Servers" tabs.
class Sidebar extends ConsumerStatefulWidget {
  const Sidebar({super.key, this.narrow = false});

  final bool narrow;

  @override
  ConsumerState<Sidebar> createState() => _SidebarState();
}

enum _New { dm, group, find }

class _SidebarState extends ConsumerState<Sidebar> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  Timer? _delay;
  List<Person> _people = const [];

  /// What limits the search: with it, only messages are looked for.
  SearchScope _scope = everywhere;

  void _setScope(SearchScope scope) {
    setState(() => _scope = scope);
    _searchEnds();
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(_searchEnds);
  }

  /// A folded panel unfolds for the search and folds back when nothing is looked for any more.
  void _searchEnds() {
    if (_focus.hasFocus || _query.text.trim().isNotEmpty || _scope != everywhere) return;
    // A limit is being chosen.
    if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
    ref.read(sidebarFoldProvider.notifier).search(false);
  }

  void _search() {
    ref.read(sidebarFoldProvider.notifier).search(true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _delay?.cancel();
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Chats are filtered at once, people are searched on the server with a small
  /// delay.
  void _onQuery(String v) {
    _delay?.cancel();
    setState(() => _people = const []);
    final q = v.trim();
    if (q.length < 2) return;
    _delay = Timer(const Duration(milliseconds: 300), () async {
      try {
        final found = await ref.read(clientProvider)?.searchPeople(query: q);
        if (mounted && _query.text.trim() == q) setState(() => _people = found ?? const []);
      } catch (_) {
        // No connection: the found chats stay.
      }
    });
  }

  /// [button]: the round one in the corner, the menu opens above it.
  Future<void> _compose({Offset at = Offset.zero, Rect? button}) async {
    final l = L10n.of(context);
    final items = [
      AppMenuItem(_New.dm, l.sideNewDm, icon: AppIcons.chat),
      AppMenuItem(_New.group, l.sideNewGroup, icon: AppIcons.group),
      AppMenuItem(_New.find, l.sideFindPerson, icon: AppIcons.search),
    ];
    final v = button == null
        ? await showAppMenu<_New>(context, at, items)
        : await showAppMenuAbove<_New>(context, button, items);
    if (!mounted) return;
    switch (v) {
      case _New.dm:
        ref.read(navigationProvider.notifier).open(AppSection.contacts);
      case _New.group:
        await showNewGroupDialog(context, ref);
      case _New.find:
        _focus.requestFocus();
      case null:
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final tab = ref.watch(sidebarTabProvider);
    final requests = ref.watch(incomingCountProvider);
    final unread = ref.watch(roomsProvider.select((r) => r.fold(0, (n, x) => n + (x.muted ? 0 : x.unread))));
    final strip = AppStrip.of(context);
    final calling = ref.watch(activeCallProvider.select((c) => c != null));
    final compact = widget.narrow && !t.touch;
    final searching = !strip && (_query.text.trim().isNotEmpty || _scope != everywhere);

    return AppThemeSpot(
      AppThemePart.sidebar,
      child: ColoredBox(
        color: t.colors.sidebar,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 56,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: strip ? 0 : 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppBadged(
                      count: requests,
                      child: AppIconButton(
                        icon: AppIcons.menu,
                        tooltip: l.sideMenu,
                        onPressed: () => showSideMenu(context, ref),
                      ),
                    ),
                    SizedBox(width: strip ? t.space.xs : 8),
                    if (strip) AppIconButton(icon: AppIcons.search, tooltip: l.sideSearch, onPressed: _search),
                    if (!strip)
                      Expanded(
                        child: AppTextField(
                          search: true,
                          fill: t.colors.search,
                          controller: _query,
                          focusNode: _focus,
                          hint: l.sideSearch,
                          onChanged: _onQuery,
                          actions: searchScopeActions(context, _scope, _setScope),
                        ),
                      ),
                    if (!t.touch && !strip) SizedBox(width: t.space.xs),
                    if (!t.touch && !strip)
                      Builder(
                        builder: (bctx) => AppIconButton(
                          icon: AppIcons.compose,
                          tooltip: l.sideCompose,
                          onPressed: () {
                            final box = bctx.findRenderObject()! as RenderBox;
                            _compose(at: box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (widget.narrow || t.touch) const PlaybackBar(),
            const ExtensionPanels(),
            AppTabs<AppSection>(
              value: tab,
              onChanged: ref.read(navigationProvider.notifier).open,
              tabs: [
                AppTab(AppSection.chats, l.navChats, icon: AppIcons.chat, count: unread),
                AppTab(AppSection.spaces, l.navSpaces, icon: AppIcons.server, count: ref.watch(spacesUnreadProvider)),
              ],
            ),
            const ConnectionBanner(),
            const UpdateBar(),
            if (_scope != everywhere && !strip)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
                child: SearchScopeChips(scope: _scope, onChanged: _setScope),
              ),
            Expanded(
              child: searching
                  ? _Found(query: _query.text.trim(), scope: _scope, people: _people)
                  : tab == AppSection.spaces
                  ? SpacesTab(autoOpen: !widget.narrow)
                  : t.touch && !strip
                  ? Stack(
                      children: [
                        const Positioned.fill(child: RoomList()),
                        Positioned(
                          right: 16,
                          bottom: 16,
                          child: Builder(
                            builder: (bctx) => AppFloatingButton(
                              main: true,
                              icon: AppIcons.compose,
                              tooltip: l.sideCompose,
                              onPressed: () {
                                final box = bctx.findRenderObject()! as RenderBox;
                                _compose(button: box.localToGlobal(Offset.zero) & box.size);
                              },
                            ),
                          ),
                        ),
                      ],
                    )
                  : const RoomList(),
            ),
            // A narrow window of a computer has the call in one line under everything.
            if (!compact || !calling) const AppThemeSpot(AppThemePart.panel, child: _CallStatus()),
            // In a call the microphone and the sound are at hand in both tabs.
            if (!compact && (tab == AppSection.spaces && !searching || calling))
              const AppThemeSpot(AppThemePart.panel, child: _UserPanel()),
          ],
        ),
      ),
    );
  }
}

/// Results: own chats by name, people from the server and messages of all chats.
class _Found extends ConsumerWidget {
  const _Found({required this.query, required this.scope, required this.people});

  final String query;
  final SearchScope scope;
  final List<Person> people;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final q = query.toLowerCase();
    final search = globalSearchProvider((text: query, scope: scope));
    final found = ref.watch(search);
    final messages = found.value?.items ?? const <FoundMessage>[];
    final words = wordsOf(query);
    // With a limit, only messages are looked for.
    final chats = q.isNotEmpty && scope == everywhere;
    final rooms = [
      for (final r in ref.watch(roomsProvider))
        if (chats &&
            !(r.unused && r.peerDeleted) &&
            (roomTitle(r, l).toLowerCase().contains(q) || (r.peer?.toLowerCase().contains(q) ?? false)))
          r,
    ];
    final known = {for (final r in rooms) ?r.peer?.toLowerCase()};
    final others = !chats ? const <Person>[] : people.where((p) => !known.contains(p.address.toLowerCase())).toList();
    if (rooms.isEmpty && others.isEmpty && messages.isEmpty) {
      if (found.isLoading) return const Center(child: AppSpinner());
      return Padding(
        padding: EdgeInsets.all(context.tokens.space.xl),
        child: AppText.muted(l.sideSearchNothing, align: TextAlign.center),
      );
    }
    return ListView(
      padding: AppLitRow.around(context.tokens, context.tokens.space.s),
      children: [
        if (rooms.isNotEmpty) AppListSection(l.sideSearchChats),
        for (final r in rooms) RoomRow(r),
        if (others.isNotEmpty) AppListSection(l.sideSearchPeople),
        for (final p in others)
          AppChatRow(
            avatar: PersonAvatar(address: p.address, name: p.displayName, size: AppChatRow.avatarSize(context)),
            title: p.displayName,
            preview: p.address,
            onTap: () => showPersonCard(context, ref, p.address),
            onMenu: (at) => showPersonMenu(context, ref, address: p.address, name: p.displayName, at: at),
          ),
        if (messages.isNotEmpty) AppListSection(l.sideSearchMessages),
        for (final m in messages) _FoundRow(m, words: words),
        if (found.value?.nextBefore != null)
          // The end of the list comes into view: look further.
          Builder(
            builder: (_) {
              WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(search.notifier).more());
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: AppSpinner()),
              );
            },
          ),
      ],
    );
  }
}

/// A found message: a press shows it in its chat.
class _FoundRow extends ConsumerWidget {
  const _FoundRow(this.found, {required this.words});

  final FoundMessage found;
  final List<String> words;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FoundMessage(:roomId, :item) = found;
    final l = L10n.of(context);
    final room = ref.watch(clientProvider)?.room(roomId: roomId);
    if (room == null) return const SizedBox.shrink();
    final title = roomTitle(room, l);
    return AppSearchHit(
      leading: RoomAvatar(room: room, title: title, size: 40, dot: false),
      name: room.kind.shared ? '$title · ${item.senderName}' : title,
      time: formatShortDate(item.ts, l),
      text: foundText(item, l, words),
      words: words,
      onTap: () {
        ref.read(selectedRoomProvider.notifier).select(roomId);
        ref.read(jumpProvider(roomId).notifier).go(item.id);
      },
    );
  }
}

/// The current call at the bottom of the side panel: where it is, camera,
/// sharing, hang up.
class _CallStatus extends ConsumerWidget {
  const _CallStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(activeCallProvider);
    if (call == null) return const _CallElsewhere();
    final l = L10n.of(context);
    final ctl = ref.read(activeCallProvider.notifier);
    final room = ref.read(clientProvider)?.room(roomId: call.roomId);
    final title = room == null ? '' : roomTitle(room, l);
    final live = call.phase == CallPhase.live;
    final ping = ref.watch(callStatsProvider.select((s) => s.value?.ping));
    return AppVoicePanel(
      status: live ? l.voiceConnected : l.callConnecting,
      connected: live,
      place: room?.kind == RoomKind.channel ? title : l.voiceIn(title),
      onOpen: () => ref.read(selectedRoomProvider.notifier).select(call.roomId),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The call is encrypted: the code to compare.
          if (ctl.code case final code?)
            AppIconButton(
              icon: AppIcons.lock,
              tooltip: '${l.callEncrypted}. ${l.codeTitle}',
              size: AppIconSize.small,
              onPressed: () => showCodeDialog(context, code),
            ),
          if (ping != null) ...[
            const AppGap.xs(),
            AppPingChip(
              ms: ping,
              label: l.statMs(ping),
              tooltip: l.statOpen,
              onTap: () => ref.read(settingsRequestProvider.notifier).open(SettingsSection.connection),
            ),
          ],
        ],
      ),
      leaveTooltip: l.callHangUp,
      onLeave: ctl.leave,
      actions: [
        AppVoiceAction(
          icon: AppIcons.camera,
          tooltip: call.cameraOn ? l.callCameraOff : l.callCameraOn,
          on: call.cameraOn,
          onPressed: () => toggleCamera(context, ref),
        ),
        if (isDesktop)
          AppVoiceAction(
            icon: call.sharing ? AppIcons.screenStop : AppIcons.screenShare,
            tooltip: call.sharing ? l.callScreenStop : l.callScreenShare,
            on: call.sharing,
            onPressed: call.sharing ? ctl.stopScreenShare : () => pickAndShareScreen(context, ref),
          ),
      ],
    );
  }
}

/// I am in a call from another device: this one can take it over.
class _CallElsewhere extends ConsumerWidget {
  const _CallElsewhere();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(elsewhereCallProvider);
    final room = call == null ? null : ref.watch(clientProvider)?.room(roomId: call.roomId);
    if (call == null || room == null) return const SizedBox.shrink();
    final l = L10n.of(context);
    final title = roomTitle(room, l);
    return AppVoiceJoinPanel(
      status: l.voiceElsewhere,
      place: room.kind == RoomKind.channel ? title : l.voiceIn(title),
      onOpen: () => ref.read(selectedRoomProvider.notifier).select(call.roomId),
      join: l.voiceMoveHere,
      onJoin: () => startCall(context, ref, call.roomId),
    );
  }
}

/// Bottom of the "Servers" tab and of any tab in a call: me, my status, microphone, sound and settings.
class _UserPanel extends ConsumerWidget {
  const _UserPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final me = ref.watch(currentSessionProvider);
    if (me == null) return const SizedBox.shrink();
    final status = ref.watch(privacyProvider)?.status ?? UserStatus.online;
    final self = ref.watch(selfAudioProvider);
    final mic = ref.watch(micOpenProvider);
    final strip = AppStrip.of(context);
    final avatar = PersonAvatar(address: me.address, name: me.displayName, size: 32, presence: statusDot(status));
    final buttons = [
      AppIconButton(
        icon: mic ? AppIcons.mic : AppIcons.micOff,
        tooltip: mic ? l.callMicOff : l.callMicOn,
        danger: !mic,
        onPressed: ref.read(selfAudioProvider.notifier).toggleMic,
      ),
      AppIconButton(
        icon: self.deafened ? AppIcons.headphonesOff : AppIcons.headphones,
        tooltip: self.deafened ? l.callSoundOn : l.callSoundOff,
        danger: self.deafened,
        onPressed: ref.read(selfAudioProvider.notifier).toggleDeafen,
      ),
      AppIconButton(
        icon: AppIcons.settings,
        tooltip: l.userSettings,
        onPressed: () => ref.read(navigationProvider.notifier).open(AppSection.settings),
      ),
    ];
    Widget pressable(Widget child) => MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => pickStatus(context, ref, d.globalPosition),
        child: child,
      ),
    );
    return AppFrame(
      place: AppFramePlace.panel,
      child: Container(
        height: strip ? null : 56,
        // In line with the voice panel above.
        padding: strip ? EdgeInsets.symmetric(vertical: t.space.s) : const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: t.colors.panel,
          border: Border(top: BorderSide(color: t.colors.border)),
        ),
        child: strip
            ? AppStripButtons(
                children: [
                  SizedBox.square(
                    dimension: t.sizes.row,
                    child: AppTooltip(
                      message: me.displayName,
                      child: pressable(Center(child: avatar)),
                    ),
                  ),
                  ...buttons.reversed,
                ],
              )
            : Row(
                spacing: t.space.xs,
                children: [
                  Expanded(
                    child: pressable(
                      Row(
                        children: [
                          avatar,
                          const AppGap.s(),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(me.displayName, style: AppTextStyle.bodyStrong, maxLines: 1),
                                AppText.caption(
                                  statusLabel(status, l, feminine: ref.watch(feminineProvider)),
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ...buttons,
                ],
              ),
      ),
    );
  }
}
