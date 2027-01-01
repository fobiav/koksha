import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/messaging/messaging.dart';
import '../../core/messaging/secret.dart';
import '../../core/settings/settings_store.dart';
import '../../features/calls/ui/call_strip.dart';
import '../../features/calls/ui/floating_stream.dart';
import '../../features/chats/state/chats_state.dart';
import '../../features/chats/ui/chat_view.dart';
import '../../features/chats/ui/secret_chat.dart';
import '../../features/contacts/state/birthdays.dart';
import '../../features/contacts/ui/contact_actions.dart';
import '../../features/spaces/state/members_panel.dart';
import '../../features/spaces/ui/members_column.dart';
import '../../features/spaces/ui/space_dialogs.dart';
import '../../l10n/l10n.dart';
import '../../ui/kit/kit.dart';
import '../../ui/theme/tokens.dart';
import '../navigation.dart';
import 'sidebar.dart';
import 'sidebar_fold.dart';

/// The main screen: chats and servers on the left, the open chat on the right.
/// A narrow window shows one of them.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _narrow = 720.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A chat was opened from anywhere: show its tab and close the windows on
    // top.
    ref.listen(selectedRoomProvider, (prev, next) {
      if (next == null || next == prev) return;
      final tab = switch (ref.read(clientProvider)?.room(roomId: next)?.kind) {
        null => ref.read(sidebarTabProvider),
        RoomKind.channel => AppSection.spaces,
        _ => AppSection.chats,
      };
      ref.read(navigationProvider.notifier).open(tab);
    });
    // Another tab: back to where the person was in it. A narrow window shows the
    // list first.
    ref.listen(sidebarTabProvider, (_, tab) {
      if (MediaQuery.sizeOf(context).width < _narrow) return;
      ref.read(lastRoomsProvider.notifier).comeBack(servers: tab == AppSection.spaces);
    });
    ref.watch(lastRoomsProvider);
    // A server invite from the link that opened the app.
    ref.listen(pendingSpaceInviteProvider, (_, next) {
      if (next == null) return;
      ref.read(pendingSpaceInviteProvider.notifier).set(null);
      ref.read(navigationProvider.notifier).open(AppSection.spaces);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) confirmJoinSpace(context, ref, next);
      });
    });

    // A personal invite: add the inviter to contacts.
    ref.listen(pendingFriendInviteProvider, (_, next) {
      if (next == null) return;
      ref.read(pendingFriendInviteProvider.notifier).set(null);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) confirmFriendInvite(context, ref, next.from, next.code);
      });
    });
    // Another person deleted the chat.
    ref.listen(clientUpdatesProvider, (_, next) {
      final u = next.value?.update;
      if (u?.kind == UpdateKind.roomDeleted) {
        showAppToast(context, L10n.of(context).roomDeletedBy(u!.body ?? '', u.title ?? ''));
      }
    });
    // Birthdays of contacts: once a day per person.
    ref.listen(birthdaysTodayProvider, (_, people) {
      final names = ref.read(birthdaysTodayProvider.notifier).takeNew(people);
      if (names.isNotEmpty) showAppToast(context, L10n.of(context).birthdayTodayHint(names.length, names.join(', ')));
    });

    final t = context.tokens;
    final selected = ref.watch(selectedRoomProvider);
    final secret = ref.watch(selectedSecretProvider);
    final parent = selected == null || secret != null
        ? null
        : ref.watch(clientProvider)?.room(roomId: selected)?.channel?.parent;
    final Widget? open = secret != null
        ? SecretChatView(key: ValueKey('secret:$secret'), chatId: secret)
        : selected != null
        ? ChatView(key: ValueKey(selected), roomId: selected)
        : null;
    return ColoredBox(
      // With a scene it is what lies behind.
      color: t.decor.scene == null ? t.colors.background : t.colors.background.withValues(alpha: 0),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < _narrow) {
            return t.touch
                ? _PhonePages(
                    page: open,
                    onBack: () => secret != null
                        ? ref.read(selectedSecretProvider.notifier).select(null)
                        : ref.read(selectedRoomProvider.notifier).select(null),
                  )
                : Column(
                    children: [
                      Expanded(child: open ?? const Sidebar(narrow: true)),
                      const AppThemeSpot(AppThemePart.panel, child: CallStrip()),
                    ],
                  );
          }
          final strip = ref.watch(sidebarFoldProvider).strip;
          final stripWidth = AppStrip.widthOf(t);
          final width = strip
              ? stripWidth
              : ref.watch(sidebarWidthProvider).clamp(sidebarMinWidth, box.maxWidth * 0.46);
          final panel = ref.watch(membersPanelProvider);
          final roomy = membersRoomy(context);
          final beside = box.maxWidth > 1100;
          final membersShown = parent != null && panel.shown(roomy: roomy) && (roomy || beside);
          final membersOver = parent != null && panel.wide && !beside;
          final membersEdge = panel.wide ? ref.watch(membersWidthProvider) : AppMembersRail.width;
          return Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: width,
                    child: AppStrip(on: strip, child: const Sidebar()),
                  ),
                  Expanded(
                    child: AppThemeSpot(
                      AppThemePart.chat,
                      child: open ?? AppChatBackground(child: Center(child: AppText.muted(L10n.of(context).chatPick))),
                    ),
                  ),
                  if (membersShown) MembersColumn(spaceId: parent, wide: panel.wide && beside),
                ],
              ),
              // In a medium window the list with names lies above the chat.
              if (membersOver)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: AppSolidGround(child: MembersColumn(spaceId: parent, wide: true)),
                ),
              if (membersShown || membersOver)
                Positioned(
                  key: const ValueKey('members edge'),
                  right: membersEdge - 3,
                  top: 0,
                  bottom: 0,
                  width: 6,
                  child: AppResizeEdge(
                    axis: Axis.horizontal,
                    onDrag: (d) => ref.read(membersPanelProvider.notifier).drag(d, strip: AppMembersRail.width),
                    onEnd: ref.read(membersPanelProvider.notifier).drop,
                  ),
                ),
              // The stream being watched is visible in other chats too.
              const Positioned.fill(child: FloatingStream()),
              // The edge of the list, it can be dragged.
              Positioned(
                key: const ValueKey('sidebar edge'),
                left: width - 3,
                top: 0,
                bottom: 0,
                width: 6,
                child: AppResizeEdge(
                  axis: Axis.horizontal,
                  onDrag: (d) => ref.read(sidebarFoldProvider.notifier).drag(d, from: width, strip: stripWidth),
                  onEnd: ref.read(sidebarFoldProvider.notifier).drop,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A phone: the chat slides over the list, which stays below as it was. Pulled
/// from the left edge it goes back.
class _PhonePages extends StatefulWidget {
  const _PhonePages({this.page, required this.onBack});

  final Widget? page;
  final VoidCallback onBack;

  @override
  State<_PhonePages> createState() => _PhonePagesState();
}

class _PhonePagesState extends State<_PhonePages> with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: widget.page == null ? 0 : 1,
  );

  /// The page on the screen; the closed one is kept until it slides away.
  late Widget? _page = widget.page;

  /// The strip at the edge that pulls the page.
  static const _edge = 24.0;

  @override
  void initState() {
    super.initState();
    _slide.addStatusListener((s) {
      if (s == AnimationStatus.dismissed && widget.page == null && _page != null) setState(() => _page = null);
    });
  }

  @override
  void didUpdateWidget(_PhonePages old) {
    super.didUpdateWidget(old);
    final page = widget.page;
    if (page != null) {
      _page = page;
      if (old.page == null) _slide.animateTo(1, curve: Curves.easeOutCubic);
    } else if (old.page != null) {
      _slide.animateBack(0, curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _drop(double velocity) {
    if (velocity > 600 || (_slide.value < 0.6 && velocity > -600)) {
      widget.onBack();
    } else {
      _slide.animateTo(1, curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.page != null;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: open,
            child: ExcludeSemantics(excluding: open, child: const Sidebar(narrow: true)),
          ),
          if (_page case final page?)
            IgnorePointer(
              ignoring: !open,
              child: SlideTransition(
                position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(_slide),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // The list below must not be seen through it.
                    AppScene(child: page),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: _edge,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragUpdate: (d) => _slide.value -= d.delta.dx / box.maxWidth,
                        onHorizontalDragEnd: (d) => _drop(d.primaryVelocity ?? 0),
                        onHorizontalDragCancel: () => _drop(0),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
