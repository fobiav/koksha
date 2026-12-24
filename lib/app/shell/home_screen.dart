import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/messaging/messaging.dart';
import '../../core/messaging/secret.dart';
import '../../core/settings/settings_store.dart';
import '../../features/calls/ui/floating_stream.dart';
import '../../features/chats/ui/chat_view.dart';
import '../../features/chats/ui/secret_chat.dart';
import '../../features/contacts/state/birthdays.dart';
import '../../features/contacts/ui/contact_actions.dart';
import '../../features/settings/ui/mic_calibration.dart';
import '../../features/spaces/state/members_panel.dart';
import '../../features/spaces/ui/members_column.dart';
import '../../features/spaces/ui/space_dialogs.dart';
import '../../l10n/l10n.dart';
import '../../ui/kit/kit.dart';
import '../../ui/theme/tokens.dart';
import '../navigation.dart';
import 'sidebar.dart';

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
    // A server invite from the link that opened the app.
    ref.listen(pendingSpaceInviteProvider, (_, next) {
      if (next == null) return;
      ref.read(pendingSpaceInviteProvider.notifier).set(null);
      ref.read(navigationProvider.notifier).open(AppSection.spaces);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) confirmJoinSpace(context, ref, next.space, next.code);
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
    return MicCalibrationOffer(
      child: ColoredBox(
        color: t.colors.background,
        child: LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < _narrow) {
              return t.touch ? _PhonePages(page: open) : open ?? const Sidebar(narrow: true);
            }
            final width = ref.watch(sidebarWidthProvider).clamp(sidebarMinWidth, box.maxWidth * 0.46);
            final panel = ref.watch(membersPanelProvider);
            final roomy = membersRoomy(context);
            final beside = box.maxWidth > 1100;
            return Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: width, child: const Sidebar()),
                    Expanded(
                      child: AppThemeSpot(
                        AppThemePart.chat,
                        child:
                            open ?? AppChatBackground(child: Center(child: AppText.muted(L10n.of(context).chatPick))),
                      ),
                    ),
                    if (parent != null && panel.shown(roomy: roomy) && (roomy || beside))
                      MembersColumn(spaceId: parent, wide: panel.wide && beside),
                  ],
                ),
                // In a medium window the list with names lies above the chat.
                if (parent != null && panel.wide && !beside)
                  Positioned(right: 0, top: 0, bottom: 0, child: MembersColumn(spaceId: parent, wide: true)),
                // The stream being watched is visible in other chats too.
                const Positioned.fill(child: FloatingStream()),
                // The edge of the list, it can be dragged.
                Positioned(
                  left: width - 3,
                  top: 0,
                  bottom: 0,
                  width: 6,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeColumn,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragUpdate: (d) => ref.read(sidebarWidthProvider.notifier).drag(d.delta.dx),
                      onHorizontalDragEnd: (_) => ref.read(sidebarWidthProvider.notifier).save(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A phone: the chat slides over the list, which stays below as it was.
class _PhonePages extends StatelessWidget {
  const _PhonePages({this.page});

  final Widget? page;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeFocus(
        excluding: page != null,
        child: ExcludeSemantics(excluding: page != null, child: const Sidebar(narrow: true)),
      ),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
        transitionBuilder: (child, animation) => SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(animation),
          child: child,
        ),
        // Nothing open: touches go to the list.
        child: page ?? const IgnorePointer(key: ValueKey('list'), child: SizedBox.expand()),
      ),
    ],
  );
}
