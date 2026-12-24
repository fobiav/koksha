import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/microphone.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Microphone test: the level while the page is open, the threshold mark and
/// "Hear myself" (the call does not hear me meanwhile).
class MicTestPanel extends ConsumerStatefulWidget {
  const MicTestPanel({super.key});

  @override
  ConsumerState<MicTestPanel> createState() => _MicTestPanelState();
}

class _MicTestPanelState extends ConsumerState<MicTestPanel> {
  late final Microphone _mic = ref.read(microphoneProvider);
  late final MicListening _listening;
  Timer? _poll;
  final _level = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    // Read here: `dispose` may no longer do it.
    _listening = ref.read(micListeningProvider.notifier);
    if (!_mic.supported) return;
    _start();
    _poll = Timer.periodic(const Duration(milliseconds: 50), (_) => _level.value = _share(_mic.testLevel()));
  }

  /// −70 dB is empty, 0 dB is the maximum.
  static double _share(double db) => ((db + 70) / 70).clamp(0, 1);

  /// Which devices the test uses: if they change, start again.
  late (String, String) _started;

  (String, String) _options() {
    final s = ref.read(settingsProvider.notifier);
    return (s.valueOf(microphoneSetting), s.valueOf(speakerSetting));
  }

  Future<void> _start() async {
    final (microphone, speaker) = _started = _options();
    try {
      await _mic.testStart(microphone: microphone, speaker: speaker);
    } catch (_) {
      // No microphone: the bar stays empty.
      return;
    }
    if (mounted) _mic.testListen(ref.read(micListeningProvider));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _level.dispose();
    if (_mic.supported) {
      unawaited(_mic.testStop());
      // State must not change while the tree is being torn down.
      unawaited(Future(() => _listening.set(false)));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mic.supported) return const SizedBox.shrink();
    final l = L10n.of(context);
    ref.listen(settingsProvider, (_, _) {
      if (_options() != _started) _start();
    });
    final gate = !watchSetting(ref, micAutoSetting);
    final mark = gate ? _share(watchSetting(ref, micThresholdSetting)) : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.section(l.micTestTitle),
          const SizedBox(height: 6),
          ValueListenableBuilder(
            valueListenable: _level,
            builder: (_, level, _) => AppLevelMeter(level: level, mark: mark),
          ),
          const AppGap.s(),
          const MicListenButton(),
          const SizedBox(height: 6),
          AppText.caption(l.micListenNote),
        ],
      ),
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
