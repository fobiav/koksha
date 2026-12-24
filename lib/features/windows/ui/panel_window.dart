import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../calls/ui/draw_layer.dart';

/// The panel at the top of the screen while sharing: who asks to control the
/// screen or controls it,
/// or tools for drawing on the screen. Dragged by any empty place.
class PanelWindow extends ConsumerWidget {
  const PanelWindow({super.key, required this.kind});

  final PanelKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final call = ref.watch(activeCallProvider);
    final open = ref.watch(appWindowsProvider).where((o) => o.target == PanelWindowTarget(kind)).firstOrNull;
    if (call == null || open == null) return ColoredBox(color: t.colors.background);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) => open.window.startDragging(),
      child: Container(
        decoration: BoxDecoration(
          color: t.colors.surface,
          border: Border.all(color: t.colors.borderStrong),
        ),
        child: switch (kind) {
          PanelKind.control => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: _Control(call: call),
          ),
          PanelKind.pen => PenPanel(
            toolbar: CallDrawToolbar(board: screenBoard(ref.read(drawingProvider.notifier).me), onScreen: true),
            onDone: ref.read(screenPenProvider.notifier).stop,
          ),
        },
      ),
    );
  }
}

class _Control extends ConsumerWidget {
  const _Control({required this.call});

  final ActiveCall call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final s = ref.watch(remoteControlProvider);
    final ctl = ref.read(remoteControlProvider.notifier);
    final by = s.controlledBy;
    // Nobody is let in without an answer, even while another one controls.
    if (s.requests.firstOrNull case final who?) {
      return Row(
        spacing: 10,
        children: [
          const AppIcon(AppIcons.remoteControl, tone: AppIconTone.warning),
          Expanded(child: AppText(l.callControlAsk(call.nameOf(who)), maxLines: 2)),
          AppButton(label: l.callControlDeny, variant: AppButtonVariant.ghost, onPressed: () => ctl.deny(who)),
          AppButton(label: l.callControlAllow, variant: AppButtonVariant.primary, onPressed: () => ctl.allow(who)),
        ],
      );
    }
    if (by == null) return const SizedBox.shrink();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 10,
          children: [
            const AppBlinkDot(),
            Expanded(child: AppText(l.callControlledBy(call.nameOf(by)), maxLines: 1)),
            SizedBox(
              width: 80,
              child: AppCheckbox(
                label: l.controlMouse,
                value: s.mouse,
                onChanged: (on) => ctl.permit(mouse: on),
              ),
            ),
            SizedBox(
              width: 116,
              child: AppCheckbox(
                label: l.controlKeyboard,
                value: s.keyboard,
                onChanged: (on) => ctl.permit(keyboard: on),
              ),
            ),
            AppButton(label: l.callControlRevoke, variant: AppButtonVariant.danger, onPressed: ctl.revoke),
          ],
        ),
        const AppGap.xs(),
        AppText.caption(l.controlEmergency, maxLines: 1),
      ],
    );
  }
}

/// Tools for drawing on the screen and "Done". Everything fits in
/// [penPanelSize]; it scrolls if the window was shrunk.
class PenPanel extends StatelessWidget {
  const PenPanel({super.key, required this.toolbar, required this.onDone});

  final Widget toolbar;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Row(
      children: [
        Expanded(child: SingleChildScrollView(child: toolbar)),
        const AppGap.s(),
        AppButton(label: L10n.of(context).penDone, onPressed: onDone),
      ],
    ),
  );
}
