import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/calls/calls.dart';
import '../core/calls/drawings_page.dart';
import '../core/calls/microphone.dart';
import '../core/calls/screen_overlay.dart';
import '../core/calls/voice_rack.dart';
import '../core/desktop/compact.dart';
import '../core/desktop/desktop.dart';
import '../core/extensions/extensions.dart';
import '../core/messaging/messaging.dart' show dataDirProvider;
import '../core/messaging/presence.dart';
import '../core/messaging/secret.dart';
import '../core/notifications/call_service.dart';
import '../core/notifications/connection.dart';
import '../core/notifications/notifications.dart';
import '../core/platform.dart';
import '../core/update/update.dart';
import '../features/auth/state/invite_links.dart';
import '../features/chats/state/shown_check.dart';
import 'life_journal.dart';
import 'unread_badges.dart';

/// Operating system services: tray and window, notifications, invite links.
/// Connected only in `main`, so interface tests do without them.
class SystemServices extends ConsumerStatefulWidget {
  const SystemServices({super.key, required this.child, this.hidden = false});

  final Widget child;

  /// Started without a window (autostart): the app goes straight to the tray.
  final bool hidden;

  @override
  ConsumerState<SystemServices> createState() => _SystemServicesState();
}

class _SystemServicesState extends ConsumerState<SystemServices> {
  /// The window has been on the screen at least once.
  bool _seen = false;

  /// Any human action resets "sleeping" (see [IdleTracker]).
  void _touch() => ref.read(idleTrackerProvider)?.touch();

  bool _onKey(KeyEvent _) {
    _touch();
    return false;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(updateProvider.notifier).start(hidden: widget.hidden));
    unawaited(
      ref.read(dataDirProvider.future).then((dir) {
        if (mounted) ref.read(extensionsProvider.notifier).start(dir);
      }),
    );
    // On Windows the launcher itself does not show the window (windows/runner).
    if (widget.hidden && !isWindows) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(desktopShellProvider)?.hide());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(lifeJournalProvider);
    ref.watch(desktopShellProvider);
    ref.watch(compactProvider);
    ref.watch(messageNotificationsProvider);
    ref.watch(popupWindowProvider);
    ref.watch(shownCheckProvider);
    ref.watch(unreadBadgesProvider);
    ref.watch(inviteLinksProvider);
    ref.watch(idleTrackerProvider);
    ref.watch(secretProtectionProvider);
    ref.watch(screenDrawingsProvider);
    ref.watch(drawingsPageProvider);
    ref.watch(micEffectsProvider);
    ref.watch(micProcessingProvider);
    ref.watch(rackStartProvider);
    ref.watch(micMemoryProvider);
    ref.watch(voiceMemoryProvider);
    ref.watch(incomingRingProvider);
    ref.watch(screenAwakeProvider);
    ref.watch(callServiceProvider);
    ref.watch(phoneConnectionProvider);
    ref.watch(phoneAwayProvider);
    ref.watch(phoneRingProvider);
    // On a phone the app may run without a window: there is nothing to draw.
    _seen = _seen || ref.watch(appOnScreenProvider);
    ref.watch(screenPenProvider);
    ref.watch(hotkeysProvider);
    ref.watch(controlPanelProvider);
    ref.watch(streamSoundsProvider);
    ref.listen(streamViewersProvider, (_, _) {});
    ref.watch(streamFlowProvider);
    ref.watch(lagProbeProvider);
    ref.watch(controlLagJournalProvider);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _touch(),
      onPointerHover: (_) => _touch(),
      onPointerSignal: (_) => _touch(),
      child: _seen ? widget.child : const SizedBox.shrink(),
    );
  }
}
