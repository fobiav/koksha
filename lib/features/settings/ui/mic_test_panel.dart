import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/mic_calibration.dart';
import '../../../core/calls/microphone.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'mic_calibration.dart';
import 'mic_presets.dart';

/// Microphone test: calibration, the level while the page is open, the threshold
/// mark and "Hear myself" (the call does not hear me meanwhile).
class MicTestPanel extends ConsumerWidget {
  const MicTestPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(microphoneProvider).supported) return const SizedBox.shrink();
    final l = L10n.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MicCalibrationButton(),
          const MicPresets(),
          const SizedBox(height: 14),
          AppText.section(l.micTestTitle),
          const SizedBox(height: 6),
          const MicLevelBar(),
          const AppGap.s(),
          const MicListenButton(),
          const SizedBox(height: 6),
          AppText.caption(l.micListenNote),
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
    final gate = !watchSetting(ref, micAutoSetting);
    final mark = gate ? _share(watchSetting(ref, micThresholdSetting)) : null;
    return ValueListenableBuilder(
      valueListenable: ref.watch(micTestProvider).level,
      builder: (_, level, _) => AppLevelMeter(level: _share(level), mark: mark),
    );
  }
}

/// "Hear myself": also next to the equalizer, to tune by ear.
class MicListenButton extends ConsumerWidget {
  const MicListenButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final on = ref.watch(micListeningProvider);
    return AppButton(
      label: on ? l.micListenStop : l.micListen,
      icon: AppIcons.headphones,
      variant: on ? AppButtonVariant.primary : AppButtonVariant.secondary,
      onPressed: () => ref.read(micListeningProvider.notifier).set(!on),
    );
  }
}
