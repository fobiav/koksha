import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/mic_presets.dart';
import '../../../core/calls/microphone.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

extension on MicPreset {
  (String, String) label(L10n l) => switch (this) {
    MicPreset.plain => (l.micPresetPlain, l.micPresetPlainNote),
    MicPreset.natural => (l.micPresetNatural, l.micPresetNaturalNote),
    MicPreset.even => (l.micPresetEven, l.micPresetEvenNote),
    MicPreset.studio => (l.micPresetStudio, l.micPresetStudioNote),
    MicPreset.noisy => (l.micPresetNoisy, l.micPresetNoisyNote),
  };
}

/// Ready-made sound of the voice: every option plays the recorded sample the way
/// others would hear it. The sample is recorded from the microphone test, which
/// runs on the same page. [recorder]: with the button that records it.
class MicPresets extends ConsumerStatefulWidget {
  const MicPresets({super.key, this.recorder = true});

  final bool recorder;

  @override
  ConsumerState<MicPresets> createState() => _MicPresetsState();
}

class _MicPresetsState extends ConsumerState<MicPresets> {
  bool _recording = false;
  bool _failed = false;

  Future<void> _record() async {
    ref.read(samplePlayerProvider.notifier).stop();
    setState(() {
      _recording = true;
      _failed = false;
    });
    var ok = false;
    try {
      ok = await ref.read(voiceSamplesProvider.notifier).record();
    } catch (_) {
      // Shown below as "nothing heard".
    }
    if (!mounted) return;
    setState(() {
      _recording = false;
      _failed = !ok;
    });
  }

  Future<void> _play(MicPreset? preset, MicValues values, {required bool chosen}) async {
    try {
      // The chosen one follows the settings, so tuning is heard at once.
      await ref.read(samplePlayerProvider.notifier).play(preset, chosen ? null : micEffectsWith(ref, values));
    } catch (_) {
      if (mounted) showAppToast(context, L10n.of(context).micSampleBroken);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final tuning = ref.watch(micTuningProvider);
    final playing = ref.watch(samplePlayerProvider);
    final player = ref.read(samplePlayerProvider.notifier);
    final mic = ref.read(microphoneProvider);

    Widget tile(MicPreset? preset, MicValues values) {
      final (title, note) = preset?.label(l) ?? (l.micPresetOwn, l.micPresetOwnNote);
      final chosen = preset == tuning.current;
      final plays = playing != null && playing.preset == preset;
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: AppPresetTile(
          title: preset == MicPreset.recommended ? '$title (${l.micPresetRecommended})' : title,
          note: note,
          hint: '+${l.milliseconds('${mic.delay(micEffectsWith(ref, values)).inMilliseconds}')}',
          selected: chosen,
          onTap: () {
            applyMicPreset(ref, preset);
            // Another one was playing: hear the choice.
            if (playing != null && !plays) _play(preset, values, chosen: true);
          },
          playing: plays,
          playTooltip: plays ? l.micPresetStop : l.micPresetPlay,
          onPlay: tuning.sample == null || _recording
              ? null
              : plays
              ? player.stop
              : () => _play(preset, values, chosen: chosen),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.micPresetsTitle),
        const SizedBox(height: 6),
        AppText.caption(tuning.sample == null ? l.micPresetsNoSample : l.micPresetsNote),
        const SizedBox(height: 8),
        if (widget.recorder) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: tuning.sample == null ? l.micSampleRecord : l.micSampleAgain,
              icon: AppIcons.mic,
              variant: AppButtonVariant.secondary,
              onPressed: _recording ? null : _record,
            ),
          ),
          const SizedBox(height: 8),
          if (_recording) ...[
            AppText(l.micSampleRecording),
            const SizedBox(height: 6),
            TweenAnimationBuilder(
              tween: Tween<double>(begin: 0, end: 1),
              duration: VoiceSamples.time,
              builder: (_, value, _) => AppProgress(value: value),
            ),
            const SizedBox(height: 8),
          ],
          if (_failed) ...[AppText(l.micCalNothing, style: AppTextStyle.bodyStrong), const SizedBox(height: 8)],
        ],
        if (tuning.own case final own?) tile(null, own),
        for (final MapEntry(key: preset, value: values) in tuning.presets.entries) tile(preset, values),
        AppText.caption(l.micPresetDelayNote),
      ],
    );
  }
}
