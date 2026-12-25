import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/calls/calls.dart';
import '../core/extensions/extensions.dart';
import '../core/platform.dart';
import '../core/windows/windows.dart';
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
    required this.child,
  });

  final WindowFrame? frame;
  final String title;

  /// Closes the menus open in the window.
  final VoidCallback closeMenus;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = frame;
    final media = MediaQuery.of(context);
    final bar = f != null && !(f.main && ref.watch(fullscreenStreamProvider) != null);
    if (f == null && isAndroid) return AppSafeFrame(child: child);
    final l = L10n.of(context);
    final mode = ref.watch(extensionsProvider.select((s) => s.mode));
    return Column(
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
                onMaximize: f.toggleMaximize,
                onClose: f.close,
                dragArea: f.dragArea,
                maximizeArea: f.maximizeArea,
                overMaximize: f.overMaximize,
                mode: mode == null
                    ? null
                    : AppTitleMode(
                        label: mode.title,
                        icon: mode.icon,
                        color: mode.color,
                        // Other windows have the names of chats there.
                        caps: mode.caps && f.main,
                        on: mode.on,
                        words: mode.words,
                        onChanged: f.main ? ref.read(extensionsProvider.notifier).switchMode : null,
                      ),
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
  }
}
