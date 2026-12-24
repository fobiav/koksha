import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/microphone.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import 'mic_test_panel.dart';

/// The microphone equalizer: the live sound comes from the microphone test,
/// which [MicTestPanel] runs on the same page.
class MicEqualizer extends ConsumerStatefulWidget {
  const MicEqualizer(this.setting, {super.key});

  final EqualizerSetting setting;

  @override
  ConsumerState<MicEqualizer> createState() => _MicEqualizerState();
}

class _MicEqualizerState extends ConsumerState<MicEqualizer> {
  late final Microphone _mic = ref.read(microphoneProvider);
  late final Timer _poll;
  final _view = ValueNotifier(const FrequencyView());
  int? _selected;

  /// The sound averaged over about a quarter of a second, for the noise line.
  List<double> _average = const [];

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(milliseconds: 50), (_) => _tick());
  }

  @override
  void dispose() {
    _poll.cancel();
    _view.dispose();
    super.dispose();
  }

  void _tick() {
    if (!_mic.supported) return;
    final now = _mic.testSpectrum();
    final old = _view.value;
    _average = _blend(_average, now.sound, (a, v) => a + (v - a) * 0.2);
    _view.value = FrequencyView(
      // Rises at once and falls smoothly: otherwise the picture flickers.
      sound: _blend(old.sound, now.sound, _fall),
      result: _blend(old.result, now.result, _fall),
      // Follows the quietest: speech has pauses, noise does not. It grows by
      // 1 dB a second in case the noise became louder.
      noise: _blend(old.noise, _average, (n, v) => v < n ? n + (v - n) * 0.3 : min(v, n + 0.05)),
      curve: _mic.response(),
    );
  }

  static double _fall(double old, double now) => now > old ? now : old + (now - old) * 0.3;

  static List<double> _blend(List<double> old, List<double> now, double Function(double old, double now) mix) =>
      old.length != now.length ? now : [for (var i = 0; i < now.length; i++) mix(old[i], now[i])];

  void _set(List<EqPoint> points) => ref.read(settingsProvider.notifier).set(widget.setting, points);

  // The slider goes from the narrowest to the widest place in equal ratios.
  static double _toWidth(double q) => log(EqPoint.maxQ / q) / log(EqPoint.maxQ / EqPoint.minQ);
  static double _toQ(double width) => EqPoint.maxQ * pow(EqPoint.minQ / EqPoint.maxQ, width).toDouble();

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final points = watchSetting(ref, widget.setting);
    final enabled = watchSetting(ref, widget.setting.enabledBy);
    final index = _selected;
    final point = enabled && index != null && index < points.length ? points[index] : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFrequencyGraph(
            view: _view,
            points: points,
            selected: _selected,
            maxPoints: EqualizerSetting.maxPoints,
            onSelect: (i) => setState(() => _selected = i),
            onChanged: enabled ? _set : null,
          ),
          const AppGap.s(),
          AppFrequencyLegend(sound: l.micEqSound, result: l.micEqResult, noise: l.micEqNoise),
          const AppGap.s(),
          if (point == null)
            AppText.caption(l.micEqHint)
          else
            Row(
              children: [
                AppText.caption(
                  '${l.hertz(point.hz.round().toString())}, '
                  '${l.decibels('${point.gain > 0 ? '+' : ''}${point.gain.toStringAsFixed(1)}')}',
                ),
                const AppGap.m(),
                AppText.caption(l.micEqWidth),
                Expanded(
                  child: AppSlider(
                    value: _toWidth(point.q),
                    onChanged: (v) => _set([...points]..[index!] = EqPoint(point.hz, point.gain, _toQ(v))),
                  ),
                ),
                AppIconButton(
                  icon: AppIcons.delete,
                  tooltip: l.micEqRemove,
                  onPressed: () {
                    setState(() => _selected = null);
                    _set([...points]..removeAt(index!));
                  },
                ),
              ],
            ),
          const AppGap.s(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              const MicListenButton(),
              AppButton(
                label: l.micEqClear,
                icon: AppIcons.undo,
                variant: AppButtonVariant.secondary,
                onPressed: enabled && points.isNotEmpty
                    ? () {
                        setState(() => _selected = null);
                        _set(const []);
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
