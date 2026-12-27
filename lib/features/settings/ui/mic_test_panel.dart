import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/mic_calibration.dart';
import '../../../core/calls/microphone.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Microphone test: the level while the page is open, the threshold of the gate and
/// listening to oneself.
class MicTestPanel extends ConsumerWidget {
  const MicTestPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(microphoneProvider).supported) return const SizedBox.shrink();
    final l = L10n.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.section(l.micTestTitle),
          const SizedBox(height: 8),
          const MicLevelBar(),
          const AppGap.s(),
          const MicListenButtons(),
          const SizedBox(height: 8),
          AppText.caption(ref.watch(newVoiceOnProvider) ? l.voiceListenNote : l.micListenNote),
        ],
      ),
    );
  }
}

/// The microphone level right now; the test runs while the bar is on screen.
class MicLevelBar extends ConsumerWidget {
  const MicLevelBar({super.key});

  /// −70 dB is empty, 0 dB is the maximum.
  static double _share(double db) => ((db + 70) / 70).clamp(0, 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The new processing has no gate to tune.
    final gate =
        !ref.watch(newVoiceOnProvider) && watchSetting(ref, voiceRackSetting) && watchSetting(ref, micGateSetting);
    final mark = gate ? _share(watchSetting(ref, micThresholdSetting)) : null;
    return ValueListenableBuilder(
      valueListenable: ref.watch(micTestProvider).level,
      builder: (_, level, _) => AppLevelMeter(level: _share(level), mark: mark),
    );
  }
}

/// "Hear myself" (the call does not hear me meanwhile) and monitoring (it does): also next to the
/// equalizer, to tune by ear.
class MicListenButtons extends ConsumerWidget {
  const MicListenButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final now = ref.watch(micListeningProvider);
    Widget button(MicListen how, String label, IconData icon) => AppButton(
      label: now == how ? l.micListenStop : label,
      icon: icon,
      variant: now == how ? AppButtonVariant.primary : AppButtonVariant.secondary,
      onPressed: () => ref.read(micListeningProvider.notifier).set(now == how ? MicListen.off : how),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            button(MicListen.alone, l.micListen, AppIcons.headphones),
            button(MicListen.live, l.micMonitor, AppIcons.mic),
          ],
        ),
        if (now == MicListen.alone) ...[
          const AppGap.s(),
          AppStatus(tone: AppStatusTone.warning, text: l.micListenAlone),
        ] else if (now == MicListen.live) ...[
          const AppGap.s(),
          AppStatus(tone: AppStatusTone.success, text: l.micMonitorOn),
        ],
      ],
    );
  }
}
