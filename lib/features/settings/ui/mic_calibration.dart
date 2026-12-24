import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/calls/mic_calibration.dart';
import '../../../core/calls/mic_presets.dart';
import '../../../core/calls/microphone.dart';
import '../../../core/log.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'mic_presets.dart';
import 'mic_test_panel.dart';

/// Offers calibration at the first start and when another microphone is chosen.
class MicCalibrationOffer extends ConsumerStatefulWidget {
  const MicCalibrationOffer({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<MicCalibrationOffer> createState() => _MicCalibrationOfferState();
}

class _MicCalibrationOfferState extends ConsumerState<MicCalibrationOffer> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _later(ref.read(calibrationOfferProvider));
  }

  void _later(String? device) {
    if (device == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _open || ref.read(calibrationOfferProvider) != device) return;
      _open = true;
      try {
        await showMicCalibration(context, ref);
      } finally {
        _open = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(calibrationOfferProvider, (_, device) => _later(device));
    return widget.child;
  }
}

/// The calibration window; closing it means "not now".
Future<void> showMicCalibration(BuildContext context, WidgetRef ref) async {
  final voices = ref.read(micVoicesProvider.notifier);
  final device = ref.read(settingsProvider.notifier).valueOf(microphoneSetting);
  await showAppDialog<void>(
    context,
    title: L10n.of(context).micCalTitle,
    width: 520,
    content: (_) => _Calibration(device),
  );
  voices.skip(device);
}

/// The button in settings; in a call the others would hear the whisper and the
/// shout.
class MicCalibrationButton extends ConsumerWidget {
  const MicCalibrationButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final busy = ref.watch(activeCallProvider.select((c) => c != null));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppButton(
          label: l.micCalOpen,
          icon: AppIcons.mic,
          onPressed: busy ? null : () => showMicCalibration(context, ref),
        ),
        const SizedBox(height: 6),
        AppText.caption(busy ? l.micCalInCall : l.micCalNote),
        const MicVoicesView(),
        const SizedBox(height: 14),
      ],
    );
  }
}

/// What calibration has found out about the chosen microphone: how loud every
/// voice is and how the automatic gain changes it.
class MicVoicesView extends ConsumerWidget {
  const MicVoicesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voice = ref.watch(micVoicesProvider)[watchSetting(ref, microphoneSetting)];
    if (voice == null) return const SizedBox.shrink();
    final l = L10n.of(context);
    // The automatic gain works after the manual one.
    watchSetting(ref, micGainSetting);
    final auto = watchSetting(ref, autoGainSetting);
    final mic = ref.read(microphoneProvider);
    String db(double v, {bool sign = false}) => l.decibels('${sign && v > 0 ? '+' : ''}${v.round()}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (name, level) in [
          (l.micCalNormal, voice.normal),
          (l.micCalWhisper, voice.whisper),
          (l.micCalShout, voice.shout),
        ])
          if (level != null)
            AppText.caption(
              auto
                  ? l.micCalResult(name, db(level), db(mic.gainFor(level), sign: true))
                  : l.micCalResultOff(name, db(level)),
            ),
      ],
    );
  }
}

extension on MicVoice {
  /// The app evens out the volume, but it cannot bring back what the sound card
  /// has lost.
  String? advice(L10n l) => switch (this) {
    MicVoice(:final normal?) when normal < -45 => l.micCalWeak,
    MicVoice(:final normal?) when normal > -12 => l.micCalOverload,
    MicVoice(:final shout?) when shout > -7 => l.micCalOverload,
    _ => null,
  };
}

enum _Step {
  intro(Duration.zero),
  quiet(Duration(seconds: 4)),
  normal(Duration(seconds: 10)),
  whisper(Duration(seconds: 6)),
  shout(Duration(seconds: 4)),
  done(Duration.zero);

  const _Step(this.time);

  final Duration time;

  _Step get next => values[index + 1];
}

class _Calibration extends ConsumerStatefulWidget {
  const _Calibration(this.device);

  final String device;

  @override
  ConsumerState<_Calibration> createState() => _CalibrationState();
}

class _CalibrationState extends ConsumerState<_Calibration> {
  /// The whisper and the shout differ from the usual voice at least by this, dB.
  static const _difference = 4;

  _Step _step = _Step.intro;
  bool _running = false;
  String? _problem;
  static const MicVoice _nothing = (normal: null, whisper: null, shout: null);
  MicVoice _voice = _nothing;

  Future<void> _run() async {
    final l = L10n.of(context);
    setState(() {
      _running = true;
      _problem = null;
    });
    String? problem;
    try {
      problem = _step == _Step.quiet ? await _recordNoise(l) : await _measure(l);
    } catch (_) {
      problem = l.micNoiseFailed;
    }
    if (!mounted) return;
    setState(() {
      _running = false;
      _problem = problem;
    });
    if (problem == null) _next();
  }

  Future<String?> _recordNoise(L10n l) async {
    // Only a sample: removing it changes the voice too, that is for the person to
    // turn on.
    return await ref.read(noiseSamplesProvider.notifier).record() ? null : l.micNoiseFailed;
  }

  Future<String?> _measure(L10n l) async {
    final level = await ref.read(microphoneProvider).measureVoice(_step.time);
    if (level == null) return l.micCalNothing;
    final v = _voice;
    switch (_step) {
      case _Step.normal:
        _voice = (normal: level, whisper: null, shout: null);
      case _Step.whisper:
        if (v.normal != null && level > v.normal! - _difference) return l.micCalTooLoud;
        _voice = (normal: v.normal, whisper: level, shout: v.shout);
      case _Step.shout:
        if (v.normal != null && level < v.normal! + _difference) return l.micCalTooQuiet;
        _voice = (normal: v.normal, whisper: v.whisper, shout: level);
      default:
    }
    // The usual voice, the whisper and the shout make one sample.
    try {
      await ref.read(voiceSamplesProvider.notifier).keep(widget.device, more: _step != _Step.normal && v != _nothing);
    } catch (e) {
      // Calibration does not need the sample.
      appLog.error('Microphone (sample)', e);
    }
    return null;
  }

  void _next() {
    final step = _step.next;
    if (step == _Step.done && _voice != _nothing) {
      ref.read(micVoicesProvider.notifier).apply(widget.device, _voice);
      // "Hear myself" must sound the way a call will.
      unawaited(ref.read(micTestProvider).restart());
    }
    setState(() {
      _step = step;
      _problem = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final (title, text, read) = switch (_step) {
      _Step.intro => (null, l.micCalIntro, null),
      _Step.quiet => (l.micCalQuiet, l.micCalQuietText, null),
      _Step.normal => (l.micCalNormal, l.micCalNormalText, l.micCalReadNormal),
      _Step.whisper => (l.micCalWhisper, l.micCalWhisperText, l.micCalReadWhisper),
      _Step.shout => (l.micCalShout, l.micCalShoutText, l.micCalReadShout),
      _Step.done => (l.micCalDone, l.micCalDoneText, null),
    };
    final measuring = _step != _Step.intro && _step != _Step.done;
    void close() => Navigator.of(context).pop();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          AppText.section(measuring ? '${l.micCalStep(_step.index, _Step.done.index - 1)}. $title' : title),
          const SizedBox(height: 6),
        ],
        AppText(text),
        if (_step == _Step.done)
          if (_voice.advice(l) case final advice?) ...[
            const AppGap.s(),
            AppText(advice, style: AppTextStyle.bodyStrong),
          ],
        if (read != null) ...[const AppGap.m(), AppCard(child: AppText.title(read))],
        // The microphone is not touched until the person agrees.
        if (_step != _Step.intro) ...[const AppGap.m(), const MicLevelBar()],
        if (_running) ...[
          const AppGap.s(),
          TweenAnimationBuilder(
            tween: Tween<double>(begin: 0, end: 1),
            duration: _step.time,
            builder: (_, value, _) => AppProgress(value: value),
          ),
        ],
        if (_problem case final p?) ...[const AppGap.s(), AppText(p, style: AppTextStyle.bodyStrong)],
        if (_step == _Step.done) ...[
          if (_voice != _nothing) ...[const AppGap.m(), const MicPresets(recorder: false)],
          const AppGap.m(),
          const Row(children: [MicListenButton()]),
        ],
        const AppGap.l(),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: switch (_step) {
            _Step.intro => [
              AppButton(label: l.micCalLater, variant: AppButtonVariant.secondary, onPressed: close),
              AppButton(label: l.micCalStart, variant: AppButtonVariant.primary, onPressed: _next),
            ],
            _Step.done => [AppButton(label: l.micCalFinish, variant: AppButtonVariant.primary, onPressed: close)],
            _ => [
              AppButton(label: l.micCalSkip, variant: AppButtonVariant.secondary, onPressed: _running ? null : _next),
              AppButton(
                label: _running
                    ? l.micCalListening
                    : _problem == null
                    ? l.micCalRecord
                    : l.micCalAgain,
                icon: AppIcons.mic,
                variant: AppButtonVariant.primary,
                onPressed: _running ? null : _run,
              ),
            ],
          },
        ),
      ],
    );
  }
}
