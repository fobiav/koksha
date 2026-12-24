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

/// Volume sliders right in a menu: of the person and, while their stream is heard, of the stream.
List<AppMenuItem<T>> volumeItems<T>(WidgetRef ref, L10n l, String user) {
  final people = ref.read(activeCallProvider)?.participants.where((p) => !p.local && p.user == user) ?? const [];
  if (people.isEmpty) return const [];
  return [
    AppMenuItem.child(_VolumeRow(label: l.callVolume, user: user)),
    if (people.any((p) => p.screenSound))
      AppMenuItem.child(_VolumeRow(label: l.screenVolume, user: user, screen: true)),
  ];
}

/// The same sliders on their own, under a button.
Future<void> showVolumeMenu(BuildContext context, WidgetRef ref, String user, Offset at) async {
  final items = volumeItems<void>(ref, L10n.of(context), user);
  if (items.isNotEmpty) await showAppMenu<void>(context, at, items);
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({required this.label, required this.user, this.screen = false});

  final String label;
  final String user;
  final bool screen;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText.caption(label, maxLines: 1),
      CallVolumeSlider(user: user, screen: screen),
    ],
  );
}
