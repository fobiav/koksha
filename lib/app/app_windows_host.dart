import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/messaging/presence.dart';
import '../core/windows/windows.dart';
import '../features/windows/ui/chat_window.dart';
import '../features/windows/ui/panel_window.dart';
import '../features/windows/ui/stream_window.dart';
import '../ui/theme/tokens.dart';
import 'app_root.dart';
import 'notice_stack.dart';

/// Draws separate windows next to the main one ([child]). It sits above it in
/// the tree, so all windows share one app state.
class AppWindowsHost extends ConsumerWidget {
  const AppWindowsHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final windows = ref.watch(appWindowsProvider);
    void touch() => ref.read(idleTrackerProvider)?.touch();
    return ViewAnchor(
      view: windows.isEmpty
          ? null
          : ViewCollection(
              views: [
                for (final o in windows)
                  o.window.view(
                    // Actions in a separate window reset "sleeping" too.
                    Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) => touch(),
                      onPointerHover: (_) => touch(),
                      onPointerSignal: (_) => touch(),
                      child: AppRoot(
                        frame: o.window.frame,
                        title: o.title,
                        scene: o.target is ChatWindowTarget || o.target is PanelWindowTarget,
                        home: _Revealed(
                          window: o.window,
                          child: Material(
                            type: MaterialType.transparency,
                            child: switch (o.target) {
                              final ChatWindowTarget t => ChatWindow(target: t),
                              final StreamWindowTarget t => StreamWindow(target: t),
                              PanelWindowTarget(:final kind) => PanelWindow(kind: kind),
                              PopupWindowTarget(:final viewers) => PopupCards(viewers: viewers),
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      child: child,
    );
  }
}

/// Shows [window] once [child] has been drawn in it.
class _Revealed extends StatefulWidget {
  const _Revealed({required this.window, required this.child});

  final NativeWindow window;
  final Widget child;

  @override
  State<_Revealed> createState() => _RevealedState();
}

class _RevealedState extends State<_Revealed> {
  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.window.reveal(context.tokens.colors.background));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
