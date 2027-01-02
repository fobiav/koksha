import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/calls/calls.dart';
import '../core/errors.dart';
import '../core/messaging/messaging.dart';
import '../core/messaging/p2p.dart';
import '../core/settings/setting.dart';
import '../core/settings/settings_request.dart';
import '../features/calls/ui/incoming_call_banner.dart';
import '../features/calls/ui/mini_call_view.dart';
import '../features/calls/ui/screen_picker.dart';
import '../features/calls/ui/stream_view.dart';
import '../features/chats/state/sticker_files.dart';
import '../features/chats/state/stickers_state.dart';
import '../features/chats/ui/saved_toast.dart';
import '../features/chats/ui/video_note.dart';
import '../features/chats/ui/youtube_card.dart';
import '../features/contacts/ui/contacts_screen.dart';
import '../features/extensions/ui/extension_layer.dart';
import '../features/reports/ui/reports_screen.dart';
import '../features/security/state/security_state.dart';
import '../features/servers/ui/servers_screen.dart';
import '../features/settings/ui/settings_screen.dart';
import '../features/settings/ui/theme_editor.dart';
import '../features/showcase/ui/showcase_screen.dart';
import '../l10n/l10n.dart';
import '../ui/kit/kit.dart';
import '../ui/theme/tokens.dart';
import 'navigation.dart';
import 'notice_stack.dart';
import 'shell/home_screen.dart';

/// The app window: the list and the chat ([HomeScreen]), with the other
/// sections and the incoming call on top.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final current = ref.watch(navigationProvider);
    // The copy of the account data is refreshed in the background while the
    // account is open.
    ref.watch(accountBackupProvider);
    // Packs from Telegram follow their originals.
    ref.watch(telegramPacksProvider);
    ref.watch(stickerWarmupProvider);
    ref.watch(ownDataWarmupProvider);
    // An imported pack is announced wherever one is.
    ref.listen(stickerImportEndsProvider, (_, next) {
      final end = next.value;
      if (end == null) return;
      if (end.error case CoreError(apiCode: ErrorCode.rateLimited)) {
        return showAppToast(context, l.stickerImportPaused, tone: AppStatusTone.danger);
      }
      if (end.error case final e?) return showError(context, e);
      showAppToast(context, l.stickerAdded(end.added!.name), tone: AppStatusTone.success);
    });
    // Call recording lives while the account is open: the saved file is
    // announced even if the call has already ended.
    ref.listen(recordingProvider.select((s) => s.notice), (_, n) {
      if (n == null) return;
      final who = n.identity == null
          ? ''
          : ref.read(activeCallProvider)?.nameOf(n.identity!) ?? n.identity!.split('|').first;
      final (text, tone) = switch (n.kind) {
        RecNoticeKind.saved => (l.callRecordSaved, AppStatusTone.success),
        RecNoticeKind.sent => (l.callRecordSent, AppStatusTone.success),
        RecNoticeKind.stoppedForbidden => (l.callRecordStoppedBy(who), AppStatusTone.warning),
        RecNoticeKind.declined => (l.callRecordDeclined, AppStatusTone.warning),
        RecNoticeKind.failed => (l.callRecordFailed, AppStatusTone.danger),
      };
      if (n.path case final path? when n.kind == RecNoticeKind.saved) {
        showSavedToast(context, path, text: text);
      } else {
        showAppToast(context, text, tone: tone);
      }
    });
    ref.listen(remoteControlProvider.select((s) => s.notice), (_, n) {
      if (n == null) return;
      final who = ref.read(activeCallProvider)?.nameOf(n.identity) ?? n.identity.split('|').first;
      final text = switch (n.kind) {
        CtlNoticeKind.denied => l.callControlDenied(who),
        CtlNoticeKind.unsupported => l.callControlUnsupported(who),
        CtlNoticeKind.timeout => l.callControlTimeout(who),
        CtlNoticeKind.stopped => l.callControlEnded,
      };
      showAppToast(context, text, tone: n.kind == CtlNoticeKind.stopped ? AppStatusTone.info : AppStatusTone.warning);
    });
    // Something asks to open settings on a given section (for example, from a
    // call).
    ref.listen(settingsRequestProvider, (_, section) {
      if (section != null) ref.read(navigationProvider.notifier).open(AppSection.settings);
    });
    ref.listen(navigationProvider, (_, s) {
      if (s != AppSection.settings) ref.read(settingsRequestProvider.notifier).clear();
    });
    ref.listen(screenPickRequestProvider, (_, _) => pickAndShareScreen(context, ref));
    // The theme editor hides settings while open and brings them back when
    // closed.
    ref.listen(themeEditorOpenProvider, (_, open) {
      if (open) {
        ref.read(navigationProvider.notifier).open(ref.read(sidebarTabProvider));
      } else {
        ref.read(settingsRequestProvider.notifier).open(SettingsSection.appearance);
      }
    });
    // The other person did not answer: tell the caller.
    ref.listen(clientUpdatesProvider, (_, next) {
      final u = next.value?.update;
      final mine = ref.read(activeCallProvider)?.call.callId;
      if (u?.kind == UpdateKind.callDeclined && u!.callId == mine && u.users.isNotEmpty) {
        final name = ref.read(activeCallProvider)?.nameOf(u.users.first) ?? u.users.first;
        showAppToast(context, l.callDeclinedBy(name));
      }
    });
    // A file from a direct transfer has finished downloading.
    ref.listen(p2pDoneProvider, (_, done) {
      if (done == null) return;
      final path = done.path;
      final name = path.split(RegExp(r'[\\/]')).last;
      showSavedToast(context, path, text: l.p2pDone(name));
    });
    final call = ref.watch(activeCallProvider);
    // The window is shrunk to a corner for the call: only the call is inside.
    if (call != null && ref.watch(miniCallProvider)) return MiniCallView(call: call);
    final full = ref.watch(fullscreenStreamProvider);
    void close() => ref.read(navigationProvider.notifier).open(ref.read(sidebarTabProvider));

    return Stack(
      children: [
        // Full-screen stream or board: the rest is hidden but not closed.
        Offstage(offstage: full != null, child: const HomeScreen()),
        if (full != null)
          Positioned.fill(
            child: AppBack(
              onBack: () => ref.read(fullscreenStreamProvider.notifier).set(null),
              child: switch (full) {
                boardTarget => const FullscreenBoardView(),
                clipTarget => const FullscreenClipView(),
                _ => FullscreenStreamView(target: full),
              },
            ),
          ),
        // Contacts, settings and the rest open as a window above the chat.
        if (!SidebarTab.isTab(current))
          Positioned.fill(
            child: AppWindowPanel(
              key: ValueKey(current),
              onClose: close,
              width: switch (current) {
                AppSection.contacts => 460,
                AppSection.servers => 760,
                AppSection.reports => 1120,
                _ => 860,
              },
              height: switch (current) {
                AppSection.settings => 680,
                AppSection.reports => 720,
                _ => null,
              },
              child: switch (current) {
                AppSection.contacts => const ContactsScreen(),
                AppSection.servers => const ServersScreen(),
                AppSection.settings => SettingsScreen(initial: ref.read(settingsRequestProvider)),
                AppSection.reports => const ReportsScreen(),
                AppSection.showcase => const ShowcaseScreen(),
                AppSection.chats || AppSection.spaces => const SizedBox.shrink(),
              },
            ),
          ),
        Positioned(right: 16, bottom: 80, child: VideoNoteCorner(covered: full != null || !SidebarTab.isTab(current))),
        if (full == null) const Positioned(right: 16, bottom: 80, child: ClipCorner()),
        const Positioned.fill(child: ExtensionLayer()),
        Positioned(
          top: t.space.l,
          left: 0,
          right: 0,
          child: const Center(child: IncomingCallBanner()),
        ),
        if (ref.watch(themeEditorOpenProvider)) const Positioned.fill(child: ThemeEditorWindow()),
        if (context.tokens.touch)
          const Positioned(top: 8, left: 8, right: 8, child: Center(child: NoticeStack()))
        else
          const Positioned(top: 12, right: 16, child: NoticeStack()),
      ],
    );
  }
}
