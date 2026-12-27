import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/calls/calls.dart';
import '../../../core/format.dart';
import '../../../core/platform.dart';
import '../../../core/sound/sounds.dart';
import '../../../core/update/update.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Answers about updates over any screen of the main window: the question
/// whether to update, "you have the latest version", an error.
class UpdateAnswers extends ConsumerStatefulWidget {
  const UpdateAnswers({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdateAnswers> createState() => _UpdateAnswersState();
}

class _UpdateAnswersState extends ConsumerState<UpdateAnswers> {
  var _open = false;

  Future<void> _answer(UpdateState s) async {
    if (_open) return;
    if (s.phase == UpdatePhase.latest) {
      showAppToast(context, L10n.of(context).updateLatest, tone: AppStatusTone.success);
      return;
    }
    _open = true;
    try {
      await (s.release == null ? _showFailed(context) : _showOffer(context, ref));
    } finally {
      _open = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(updateProvider, (prev, s) {
      if (s.asked != (prev?.asked ?? 0)) _answer(s);
    });
    return widget.child;
  }
}

Future<void> _showOffer(BuildContext context, WidgetRef ref) async {
  ref.read(soundPlayerProvider).play(AppSound.update);
  final l = L10n.of(context);
  await showAppDialog<void>(
    context,
    title: l.updateTitle(ref.read(updateProvider).release!.version),
    content: (_) => const _Offer(),
    actions: (ctx) => [
      AppButton(
        label: l.updateLater,
        variant: AppButtonVariant.ghost,
        onPressed: () {
          ref.read(updateProvider.notifier).later();
          Navigator.of(ctx).pop();
        },
      ),
      const _UpdateButton(),
    ],
  );
}

class _Offer extends ConsumerWidget {
  const _Offer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final s = ref.watch(updateProvider);
    // It did not work out while the window was open: the error window follows.
    ref.listen(updateProvider.select((s) => s.phase), (_, phase) {
      if (phase != UpdatePhase.failed) return;
      Navigator.of(context).pop();
      _showFailed(Navigator.of(context).context);
    });
    // The installer of the phone is open: nothing to wait for here.
    ref.listen(updateProvider.select((s) => s.agreed), (was, now) {
      if (isAndroid && was == true && !now && ref.read(updateProvider).phase == UpdatePhase.ready) {
        Navigator.of(context).pop();
      }
    });
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          isAndroid
              ? l.updateTextPhone(ref.watch(updaterProvider).version, formatSize(s.release?.size.toInt() ?? 0, l))
              : l.updateText(ref.watch(updaterProvider).version),
        ),
        if (ref.watch(activeCallProvider.select((c) => c != null))) ...[
          const AppGap.m(),
          AppStatus(tone: AppStatusTone.warning, text: l.updateCall),
        ],
        if (s.agreed) ...[
          const AppGap.m(),
          AppProgress(value: s.percent / 100),
          const AppGap.xs(),
          AppText.caption(l.updateDownloading(s.percent)),
        ],
      ],
    );
    // Enter agrees, Esc closes the window as any other one.
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.enter): ref.read(updateProvider.notifier).install},
      child: Focus(autofocus: true, child: content),
    );
  }
}

/// "Update": waits here while the new version is being downloaded.
class _UpdateButton extends ConsumerWidget {
  const _UpdateButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppButton(
    label: L10n.of(context).updateNow,
    icon: AppIcons.update,
    variant: AppButtonVariant.primary,
    busy: ref.watch(updateProvider.select((s) => s.agreed)),
    onPressed: ref.read(updateProvider.notifier).install,
  );
}

Future<void> _showFailed(BuildContext context) {
  final l = L10n.of(context);
  return showAppDialog<void>(
    context,
    title: l.updateNow,
    content: (_) => AppStatus(tone: AppStatusTone.warning, text: isAndroid ? l.updateFailedPhone : l.updateFailed),
    actions: (ctx) => [
      AppButton(label: l.close, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.updateOpenPage,
        icon: AppIcons.openExternal,
        variant: AppButtonVariant.primary,
        onPressed: () {
          Navigator.of(ctx).pop();
          launchUrl(Uri.parse(releasesPage), mode: LaunchMode.externalApplication).ignore();
        },
      ),
    ],
  );
}

/// A line above the chat list: a new version is waiting.
class UpdateBar extends ConsumerWidget {
  const UpdateBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(updateProvider);
    final waits = s.phase == UpdatePhase.ready || s.phase == UpdatePhase.available;
    if (s.release == null || !waits && !s.agreed) return const SizedBox.shrink();
    final l = L10n.of(context);
    if (AppStrip.of(context)) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: AppStripButtons(
          children: [
            if (s.agreed)
              const AppSpinner()
            else
              AppIconButton(
                icon: AppIcons.update,
                tooltip: l.updateBar(s.release!.version),
                accent: true,
                onPressed: () => ref.read(updateProvider.notifier).check(ask: true),
              ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: AppCard(
        padding: 10,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(l.updateBar(s.release!.version)),
            const AppGap.s(),
            if (s.agreed)
              AppProgress(value: s.percent / 100)
            else
              AppButton(
                label: l.updateNow,
                icon: AppIcons.update,
                variant: AppButtonVariant.primary,
                onPressed: () => ref.read(updateProvider.notifier).check(ask: true),
              ),
          ],
        ),
      ),
    );
  }
}

/// The version of the app and updates in settings.
class UpdatePanel extends ConsumerWidget {
  const UpdatePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final updater = ref.watch(updaterProvider);
    final s = ref.watch(updateProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.updateVersion(updater.version)),
        if (updater.supported) ...[
          const AppGap.s(),
          AppText.muted(switch (s.phase) {
            UpdatePhase.idle || UpdatePhase.checking => l.updateChecking,
            UpdatePhase.latest => l.updateLatest,
            UpdatePhase.downloading => l.updateDownloading(s.percent),
            UpdatePhase.available || UpdatePhase.ready => l.updateBar(s.release!.version),
            UpdatePhase.failed => isAndroid ? l.updateFailedPhone : l.updateFailed,
          }),
          const AppGap.s(),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: s.release == null ? l.updateCheck : l.updateNow,
              icon: s.release == null ? AppIcons.retry : AppIcons.update,
              variant: s.release == null ? AppButtonVariant.secondary : AppButtonVariant.primary,
              busy: s.phase == UpdatePhase.checking,
              onPressed: () => ref.read(updateProvider.notifier).check(ask: true),
            ),
          ),
        ],
      ],
    );
  }
}
