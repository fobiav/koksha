import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../calls/ui/call_volume.dart';
import '../../calls/ui/stream_lag_panel.dart';
import '../../calls/ui/stream_view.dart';

/// Content of a separate stream window: video over the whole window,
/// participants' drawings on top, buttons on hover. The window has no frame: it
/// is dragged by any place and resized by the edges.
class StreamWindow extends ConsumerStatefulWidget {
  const StreamWindow({super.key, required this.target});

  final StreamWindowTarget target;

  @override
  ConsumerState<StreamWindow> createState() => _StreamWindowState();
}

class _StreamWindowState extends ConsumerState<StreamWindow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final target = widget.target;
    final call = ref.watch(activeCallProvider);
    final open = ref.watch(appWindowsProvider).where((o) => o.target == target).firstOrNull;
    if (call == null || open == null) return ColoredBox(color: t.colors.background);
    final windows = ref.read(appWindowsProvider.notifier);
    final sound = call.participants.any((p) => p.identity == target.identity && p.screenSound);
    return open.window.resizeArea(
      MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) => open.window.startDragging(),
          child: ColoredBox(
            color: t.colors.background,
            child: Stack(
              fit: StackFit.expand,
              children: [
                StreamPicture(target: target),
                if (target.screen && ref.watch(lagShownProvider))
                  Positioned(
                    left: t.space.s,
                    top: t.space.s,
                    bottom: t.space.s,
                    child: IgnorePointer(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topLeft,
                        child: StreamLagPanel(identity: target.identity),
                      ),
                    ),
                  ),
                if (_hover && (!target.screen || sound))
                  Positioned(
                    left: t.space.s,
                    right: t.space.s,
                    bottom: t.space.s,
                    child: Center(
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 320),
                        padding: EdgeInsets.symmetric(horizontal: t.space.s),
                        decoration: BoxDecoration(
                          color: t.colors.background.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(t.radii.m),
                        ),
                        // The slider is being dragged, not the window.
                        child: GestureDetector(
                          onPanStart: (_) {},
                          child: Row(
                            children: [
                              const AppIcon(AppIcons.voiceChannel, size: 16),
                              Expanded(
                                child: CallVolumeSlider(user: target.identity.split('|').first, screen: target.screen),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_hover)
                  Positioned(
                    top: t.space.s,
                    right: t.space.s,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: t.colors.background.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(t.radii.m),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          if (target.screen)
                            AppIconButton(
                              icon: AppIcons.connection,
                              tooltip: ref.watch(lagShownProvider) ? l.lagHide : l.lagShow,
                              active: ref.watch(lagShownProvider),
                              onPressed: ref.read(lagShownProvider.notifier).toggle,
                            ),
                          AppIconButton(
                            icon: AppIcons.pin,
                            tooltip: open.onTop ? l.windowOnTopOff : l.windowOnTop,
                            active: open.onTop,
                            onPressed: () => windows.setOnTop(target, !open.onTop),
                          ),
                          AppIconButton(
                            icon: AppIcons.close,
                            tooltip: l.windowReturn,
                            onPressed: () => windows.close(target),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
