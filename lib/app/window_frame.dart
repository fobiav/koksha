import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/calls/calls.dart';
import '../core/windows/windows.dart';
import '../l10n/l10n.dart';
import '../ui/kit/kit.dart';

/// Window content under its own title bar. Without [frame] (phone, system
/// frame) and in full screen there is no bar.
class WindowFrameHost extends ConsumerWidget {
  const WindowFrameHost({super.key, required this.frame, required this.title, required this.child});

  final WindowFrame? frame;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = frame;
    final media = MediaQuery.of(context);
    final bar = f != null && !(f.main && ref.watch(fullscreenStreamProvider) != null);
    final l = L10n.of(context);
    return Column(
      children: [
        if (bar)
          ListenableBuilder(
            listenable: f,
            builder: (context, _) => AppTitleBar(
              title: title,
              labels: (minimize: l.windowMinimize, maximize: l.windowMaximize, close: l.close),
              maximized: f.maximized,
              onMinimize: f.minimize,
              onMaximize: f.toggleMaximize,
              onClose: f.close,
              dragArea: f.dragArea,
              maximizeArea: f.maximizeArea,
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
