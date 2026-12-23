import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Volume slider of a person or ([screen]) of their stream: 0–200 %, changes at
/// once, remembered for later calls; a double click sets 100 %.
class CallVolumeSlider extends ConsumerWidget {
  const CallVolumeSlider({super.key, required this.user, this.screen = false});

  final String user;
  final bool screen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final ctl = ref.read(activeCallProvider.notifier);
    ref.watch(callVolumesProvider);
    final value = ref.read(callVolumesProvider.notifier).of(user, screen: screen);
    final percent = l.callVolumePercent((value * 100).round());
    return Row(
      children: [
        Expanded(
          child: AppSlider(
            value: value,
            max: 2,
            divisions: 40,
            label: percent,
            onChanged: (v) => ctl.setVolume(user, v, screen: screen),
            onReset: () => ctl.setVolume(user, 1, screen: screen),
          ),
        ),
        SizedBox(width: 48, child: AppText(percent, maxLines: 1)),
      ],
    );
  }
}

/// A person's volume; while they share a screen with sound, the stream volume
/// too.
Future<void> showVolumeDialog(
  BuildContext context,
  WidgetRef ref,
  String user,
  String name, {
  bool screen = false,
}) async {
  final l = L10n.of(context);
  final both =
      screen || (ref.read(activeCallProvider)?.participants.any((p) => p.user == user && p.screenSound) ?? false);
  await showAppDialog<void>(
    context,
    title: l.callVolumeOf(name),
    content: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (both) AppText.section(l.volumeVoice),
        CallVolumeSlider(user: user),
        if (both) ...[const AppGap.s(), AppText.section(l.volumeStream), CallVolumeSlider(user: user, screen: true)],
        const AppGap.xs(),
        AppText.caption(l.volumeHint),
      ],
    ),
    actions: (ctx) => [AppButton(label: l.close, onPressed: () => Navigator.of(ctx).pop())],
  );
}
