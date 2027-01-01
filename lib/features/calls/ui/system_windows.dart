import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';

/// What a window of the system is called here; the other side may have another language.
String systemWindowName(SystemWindow w, L10n l) => switch (w) {
  SystemWindow.commandLine => l.systemCommandLine,
  SystemWindow.powerShell => l.systemPowerShell,
  SystemWindow.terminal => l.systemTerminal,
  SystemWindow.registry => l.systemRegistry,
  SystemWindow.taskManager => l.systemTaskManager,
  SystemWindow.management => l.systemManagement,
  SystemWindow.run => l.systemRun,
  SystemWindow.winKey => l.systemWinKey,
};

/// The answers to the one who asks for a window of the system.
List<Widget> systemAskButtons(L10n l, RemoteControlController ctl, ClosedWindow asked) => [
  AppButton(label: l.callControlDeny, variant: AppButtonVariant.ghost, onPressed: ctl.denySystem),
  // A combination of keys is not a window.
  if (asked.kind != SystemWindow.winKey)
    AppButton(label: l.controlSystemOne, onPressed: () => ctl.allowSystem(SystemAccess.one)),
  AppButton(label: l.controlSystemAll, onPressed: () => ctl.allowSystem(SystemAccess.all)),
];

/// Over the screen I control: a window there has not taken my input, and a way to ask for it.
class ClosedWindowNote extends ConsumerWidget {
  const ClosedWindowNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final note = ref.watch(remoteControlProvider.select((s) => s.closed));
    if (note == null) return const SizedBox.shrink();
    final t = context.tokens;
    final l = L10n.of(context);
    final what = systemWindowName(note.what, l);
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: EdgeInsets.all(t.space.m),
        padding: EdgeInsets.fromLTRB(t.space.m, t.space.s, t.space.s, t.space.s),
        decoration: BoxDecoration(color: t.colors.surface, borderRadius: BorderRadius.circular(t.radii.m)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: t.space.s,
          children: [
            const AppIcon(AppIcons.systemWindows, tone: AppIconTone.warning),
            Flexible(
              child: AppText(switch (note.stage) {
                ClosedStage.closed => l.controlClosed(what),
                ClosedStage.asked => l.controlClosedWaiting,
                ClosedStage.refused => l.controlClosedRefused(what),
              }, maxLines: 2),
            ),
            if (note.stage == ClosedStage.closed)
              AppButton(
                label: l.controlClosedAsk,
                variant: AppButtonVariant.primary,
                onPressed: ref.read(remoteControlProvider.notifier).askSystem,
              ),
          ],
        ),
      ),
    );
  }
}
