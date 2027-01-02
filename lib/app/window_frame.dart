import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/calls/calls.dart';
import '../core/desktop/compact.dart';
import '../core/extensions/extensions.dart';
import '../core/platform.dart';
import '../core/windows/windows.dart';
import '../features/chats/ui/playback_bar.dart';
import '../features/extensions/ui/extension_switches.dart';
import '../l10n/l10n.dart';
import '../ui/kit/kit.dart';

/// Window content under its own title bar. Without [frame] (phone, system
/// frame) and in full screen there is no bar.
class WindowFrameHost extends ConsumerWidget {
  const WindowFrameHost({
    super.key,
    required this.frame,
    required this.title,
    required this.closeMenus,
    required this.inside,
    required this.child,
  });

  final WindowFrame? frame;
  final String title;

  /// Closes the menus open in the window.
  final VoidCallback closeMenus;

  /// A place inside the window, for the menu of the bar: the bar itself is above all screens.
  final BuildContext? Function() inside;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = frame;
    final media = MediaQuery.of(context);
    final bar = f != null && !(f.main && ref.watch(fullscreenStreamProvider) != null);
    if (f == null && isAndroid) return AppSafeFrame(child: child);
    final l = L10n.of(context);
    final extensions = ref.watch(extensionsProvider);
    final marking = extensions.marking;
    // The compact window has one screen and no room for anything else here.
    final compact = f != null && f.main ? ref.watch(compactProvider) : null;
    final small = compact?.on ?? false;
    final mini = f != null && f.main && ref.watch(miniCallProvider);
    final mode = ref.read(compactProvider.notifier);
    final switches = f != null && f.main && !small
        ? extensionSwitches(ref, l, extensions.switches)
        : const <AppSwitchChipData>[];
    final player = bar && f.main && !small ? playbackData(ref, l, screen: inside) : null;
    final content = Column(
      children: [
        if (bar)
          ListenableBuilder(
            listenable: f,
            // The bar is above the screens, so a press on it does not reach the
            // barrier of an open menu.
            builder: (context, _) => Listener(
              onPointerDown: (_) => closeMenus(),
              child: AppTitleBar(
                title: title,
                labels: (minimize: l.windowMinimize, maximize: l.windowMaximize, close: l.close),
                maximized: f.maximized,
                onMinimize: f.minimize,
                onMaximize: small || mini ? null : f.toggleMaximize,
                onClose: f.close,
                dragArea: f.dragArea,
                maximizeArea: f.maximizeArea,
                overMaximize: f.overMaximize,
                look: marking == null
                    ? null
                    : AppTitleLook(
                        on: marking.running,
                        color: switch (marking.toggle.color) {
                          final c? => parseColorHex(c),
                          null => null,
                        },
                        // Other windows have the names of chats there.
                        caps: marking.toggle.caps && f.main,
                      ),
                actions: [
                  if (compact != null && small && !mini)
                    AppTitleAction(
                      icon: AppIcons.pin,
                      label: compact.onTop ? l.windowOnTopOff : l.windowOnTop,
                      // White while it holds the window on top, like a lamp; blue is an offer.
                      active: !compact.onTop,
                      onPressed: () => mode.setOnTop(!compact.onTop),
                    ),
                  if (compact != null && mode.available && !mini)
                    AppTitleAction(
                      icon: small ? AppIcons.compactExit : AppIcons.compact,
                      label: small ? l.compactExit : l.compactMode,
                      active: true,
                      onPressed: () => mode.set(!small),
                    ),
                ],
                switches: switches,
                player: player,
                moreLabel: l.extSwitchMore,
                onMore: (from, at) {
                  if (inside() case final place?) {
                    unawaited(showExtensionSwitches(place, switches.sublist(from), at, l));
                  }
                },
              ),
            ),
          ),
        Expanded(
          // Dialogs and menus count space without the bar.
          child: MediaQuery(
            data: bar ? media.copyWith(size: Size(media.size.width, media.size.height - AppTitleBar.height)) : media,
            child: child,
          ),
        ),
      ],
    );
    // The hints of the bar need a place to stand in.
    return f == null ? content : Overlay.wrap(child: content);
  }
}
