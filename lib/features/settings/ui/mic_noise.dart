import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/microphone.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'mic_test_panel.dart';

/// Noise removal by a sample: the switch and the recording. The sound comes from
/// the microphone test, which [MicTestPanel] runs on the same page.
class MicNoiseRow extends ConsumerStatefulWidget {
  const MicNoiseRow({super.key});

  @override
  ConsumerState<MicNoiseRow> createState() => _MicNoiseRowState();
}

class _MicNoiseRowState extends ConsumerState<MicNoiseRow> {
  bool _recording = false;
  bool _failed = false;

  Future<void> _record() async {
    setState(() {
      _recording = true;
      _failed = false;
    });
    var ok = false;
    try {
      ok = await ref.read(noiseSamplesProvider.notifier).record();
    } catch (_) {
      // Shown below as "nothing heard".
    }
    if (!mounted) return;
    if (ok) ref.read(settingsProvider.notifier).set(micDenoiseSetting, true);
    setState(() {
      _recording = false;
      _failed = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final recorded = ref.watch(noiseSamplesProvider).containsKey(watchSetting(ref, microphoneSetting));
    final note = switch ((_recording, _failed, recorded)) {
      (true, _, _) => l.micNoiseRecording,
      (_, true, _) => l.micNoiseFailed,
      (_, _, true) => l.micNoiseReady,
      _ => l.micNoiseMissing,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCheckbox(
          value: watchSetting(ref, micDenoiseSetting),
          label: micDenoiseSetting.title(l),
          description: micDenoiseSetting.description!(l),
          onChanged: (v) => ref.read(settingsProvider.notifier).set(micDenoiseSetting, v),
        ),
        AppButton(
          label: recorded ? l.micNoiseRecordAgain : l.micNoiseRecord,
          icon: AppIcons.mic,
          variant: AppButtonVariant.secondary,
          onPressed: _recording ? null : _record,
        ),
        const SizedBox(height: 6),
        AppText.caption(note),
        const SizedBox(height: 14),
      ],
    );
  }
}
