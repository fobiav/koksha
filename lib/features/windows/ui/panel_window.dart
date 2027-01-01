import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/windows/windows.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../calls/ui/draw_layer.dart';
import '../../calls/ui/system_windows.dart';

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
        color: t.colors.surface,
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
      return _Question(
        icon: AppIcons.remoteControl,
        title: l.callControlAsk(call.nameOf(who)),
        note: l.controlSystemNote,
        answers: [
          AppButton(label: l.callControlDeny, variant: AppButtonVariant.ghost, onPressed: () => ctl.deny(who)),
          AppButton(label: l.callControlAllow, variant: AppButtonVariant.primary, onPressed: () => ctl.allow(who)),
        ],
      );
    }
    if (by == null) return const SizedBox.shrink();
    if (s.systemAsk case final asked?) {
      return _Question(
        icon: AppIcons.systemWindows,
        title: l.controlSystemAsk(call.nameOf(by), systemWindowName(asked.kind, l)),
        note: l.controlSystemWarning,
        answers: systemAskButtons(l, ctl, asked),
      );
    }
    final t = context.tokens;
    Widget part(IconData icon, String label, bool value, ValueChanged<bool> onChanged) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: t.space.s,
      children: [
        AppIcon(icon, size: 16),
        AppText(label, maxLines: 1),
        Semantics(
          label: label,
          child: AppSwitch(value: value, onChanged: onChanged),
        ),
      ],
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: t.space.s,
      children: [
        Row(
          spacing: t.space.s,
          children: [
            const AppBlinkDot(),
            Expanded(child: AppText(l.callControlledBy(call.nameOf(by)), maxLines: 1)),
            AppButton(label: l.callControlRevoke, variant: AppButtonVariant.danger, onPressed: ctl.revoke),
          ],
        ),
        Wrap(
          spacing: t.space.l,
          runSpacing: t.space.s,
          children: [
            part(AppIcons.mouse, l.controlMouse, s.mouse, (on) => ctl.permit(mouse: on)),
            part(AppIcons.keyboard, l.controlKeyboard, s.keyboard, (on) => ctl.permit(keyboard: on)),
            part(
              AppIcons.systemWindows,
              l.controlSystem,
              s.system != SystemAccess.none,
              (on) => ctl.allowSystem(on ? SystemAccess.all : SystemAccess.none),
            ),
          ],
        ),
        AppText.caption(
          '${switch (s.system) {
            SystemAccess.none => l.controlSystemIsClosed,
            SystemAccess.one => l.controlSystemOneOpen(systemWindowName(s.opened!, l)),
            SystemAccess.all => l.controlSystemIsOpen,
          }} ${l.controlEmergency}',
          maxLines: 1,
        ),
      ],
    );
  }
}

/// What is asked, what it means, and the answers.
class _Question extends StatelessWidget {
  const _Question({required this.icon, required this.title, required this.note, required this.answers});

  final IconData icon;
  final String title;
  final String note;
  final List<Widget> answers;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.tokens.space.s,
    children: [
      Row(
        spacing: context.tokens.space.s,
        children: [
          AppIcon(icon, tone: AppIconTone.warning),
          Expanded(child: AppText(title, maxLines: 1)),
        ],
      ),
      AppText.muted(note, maxLines: 3),
      AppButtons(end: true, children: answers),
    ],
  );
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
