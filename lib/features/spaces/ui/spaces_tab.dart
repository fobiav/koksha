import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../calls/ui/call_actions.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../contacts/ui/person_card.dart';
import '../../contacts/ui/person_menu.dart';
import '../state/members_panel.dart';
import '../state/spaces_state.dart';
import 'proposals.dart';
import 'space_dialogs.dart';

/// The "Servers" tab in the side panel: the list of servers or, when one is
/// open, its channels with a back arrow.
class SpacesTab extends ConsumerWidget {
  const SpacesTab({super.key, this.autoOpen = true});

  /// Opening a server also opens its first text channel (in a narrow window the
  /// channel would cover the list).
  final bool autoOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final space = ref.watch(openSpaceProvider);
    return space == null ? _SpaceList(autoOpen: autoOpen) : _ChannelList(space: space);
  }
}

class _SpaceList extends ConsumerWidget {
  const _SpaceList({required this.autoOpen});

  final bool autoOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final spaces = ref.watch(spacesProvider);
    return ListView(
      padding: const EdgeInsets.all(6),
      children: [
        for (final s in spaces)
          AppChatRow(
            avatar: RoomAvatar(room: s.space, title: s.space.title, size: 48),
            title: s.space.title,
            preview: l.membersCount(s.space.memberCount),
            mark: s.space.myRole == Role.owner ? AppIcons.owner : null,
            unread: s.unread,
            onTap: () {
              ref.read(selectedSpaceProvider.notifier).select(s.space.roomId);
              final first = autoOpen ? firstTextChannel(s) : null;
              if (first != null) ref.read(selectedRoomProvider.notifier).select(first.roomId);
            },
            onMenu: (at) => showSpaceMenu(context, ref, s, at),
          ),
        if (spaces.isEmpty) Padding(padding: EdgeInsets.all(t.space.m), child: AppText.muted(l.spacesEmpty)),
        AppAddRow(icon: AppIcons.add, label: l.sideCreateSpace, onTap: () => showNewSpaceDialog(context, ref)),
        AppAddRow(icon: AppIcons.personAdd, label: l.sideJoinSpace, onTap: () => showJoinSpaceDialog(context, ref)),
      ],
    );
  }
}

/// Server header and channels: text first, then voice.
class _ChannelList extends ConsumerWidget {
  const _ChannelList({required this.space});

  final SpaceItem space;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final s = space;
    final calls = ref.watch(knownCallsProvider);
    bool isVoice(RoomItem c) => c.channel?.voice == true;
    final text = s.channels.where((c) => !isVoice(c)).toList();
    final voice = s.channels.where(isVoice).toList();

    Widget? addButton({required bool voice}) => s.space.canCreateChannels
        ? AppIconButton(
            icon: AppIcons.add,
            iconSize: 16,
            tooltip: l.channelNew,
            onPressed: () => showNewChannelDialog(context, ref, s, voice: voice),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 51,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: t.colors.border)),
          ),
          child: Row(
            children: [
              AppIconButton(
                icon: AppIcons.back,
                tooltip: l.spacesBack,
                onPressed: () => ref.read(selectedSpaceProvider.notifier).select(null),
              ),
              const AppGap.s(),
              RoomAvatar(room: s.space, title: s.space.title, size: 32),
              const AppGap.s(),
              Expanded(child: AppText.heading(s.space.title, maxLines: 1)),
              AppIconButton(
                icon: AppIcons.personAdd,
                tooltip: s.space.canInvite ? l.spaceInvite : l.proposeTitle,
                onPressed: () =>
                    s.space.canInvite ? showSpaceInviteDialog(context, ref, s) : showProposeDialog(context, ref, s),
              ),
              Builder(
                builder: (bctx) => AppBadged(
                  count: s.space.proposals,
                  child: AppIconButton(
                    icon: AppIcons.settings,
                    tooltip: s.space.proposals > 0 ? l.spaceMenuProposals(s.space.proposals) : l.spaceMenu,
                    onPressed: () {
                      final box = bctx.findRenderObject()! as RenderBox;
                      showSpaceMenu(context, ref, s, box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(6),
            children: [
              const SizedBox(height: 6),
              AppListSection(l.channelsText, trailing: addButton(voice: false)),
              for (final ch in text) ..._channel(context, ref, ch, calls[ch.roomId]),
              const SizedBox(height: 6),
              AppListSection(l.channelsVoice, trailing: addButton(voice: true)),
              for (final ch in voice) ..._channel(context, ref, ch, calls[ch.roomId]),
            ],
          ),
        ),
      ],
    );
  }

  /// A channel row and under it those who are in its call now.
  List<Widget> _channel(BuildContext context, WidgetRef ref, RoomItem ch, CallInfo? call) {
    final active = ref.watch(activeCallProvider);
    return [
      AppChannelRow(
        icon: ch.channel?.voice == true ? AppIcons.voiceChannel : AppIcons.channel,
        live: call != null,
        title: ch.title,
        strong: ch.unread > 0 || ch.markedUnread,
        selected: ch.roomId == ref.watch(selectedRoomProvider),
        trailing: _ChannelTrailing(channel: ch),
        onTap: () => ch.channel?.voice == true
            ? enterVoiceChannel(context, ref, ch.roomId)
            : ref.read(selectedRoomProvider.notifier).select(ch.roomId),
        onMenu: (at) => showChannelMenu(context, ref, space, ch, at),
      ),
      for (final m in _uniqueUsers(call))
        Padding(
          padding: const EdgeInsets.only(left: 28),
          child: AppListTile(
            dense: true,
            leading: PersonAvatar(address: m.user, name: m.name, size: 24, dot: false),
            title: m.name,
            selected: active?.roomId == ch.roomId && m.me,
            onTap: m.me ? null : () => showPersonCard(context, ref, m.user),
            onMenu: m.me ? null : (at) => showPersonMenu(context, ref, address: m.user, name: m.name, at: at, room: ch),
          ),
        ),
    ];
  }
}

/// Call participants, one per person (a person may have several devices).
List<CallMemberInfo> _uniqueUsers(CallInfo? call) {
  if (call == null) return const [];
  final seen = <String>{};
  return [
    for (final m in call.members)
      if (seen.add(m.user)) m,
  ];
}

/// Enter a voice channel: open it and join the call. If another call is on,
/// leave it first.
Future<void> enterVoiceChannel(BuildContext context, WidgetRef ref, String roomId) async {
  final active = ref.read(activeCallProvider);
  if (active?.roomId == roomId) {
    ref.read(selectedRoomProvider.notifier).select(roomId);
    return;
  }
  if (active != null) await ref.read(activeCallProvider.notifier).leave();
  if (context.mounted) await startCall(context, ref, roomId);
}

class _ChannelTrailing extends ConsumerWidget {
  const _ChannelTrailing({required this.channel});

  final RoomItem channel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final id = channel.roomId;
    final voice = channel.channel?.voice == true;
    final chatOpen = voice && ref.watch(voiceChatProvider) && ref.watch(selectedRoomProvider) == id;
    final icons = [
      if (channel.channel?.private == true) const AppIcon(AppIcons.lock, tone: AppIconTone.muted, size: 14),
      if (channel.muted) const AppIcon(AppIcons.muted, tone: AppIconTone.muted, size: 14),
      if (channel.unread > 0 || channel.markedUnread) AppBadge(count: channel.unread, muted: channel.muted),
      // The row itself joins the call, this only opens the chat.
      if (voice)
        AppIconButton(
          icon: AppIcons.chat,
          tooltip: chatOpen ? l.voiceChatHide : l.voiceChatShow,
          size: 24,
          iconSize: 15,
          active: chatOpen,
          onPressed: () {
            final chat = ref.read(voiceChatProvider.notifier);
            if (chatOpen) return chat.toggle();
            chat.show();
            ref.read(selectedRoomProvider.notifier).select(id);
          },
        ),
    ];
    if (icons.isEmpty) return const SizedBox.shrink();
    return Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: icons);
  }
}
