import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/extensions/extensions.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// The switches of the enabled extensions, for the title bar and the side menu of a phone. [ref] has
/// to outlive the widget that shows them.
List<AppSwitchChipData> extensionSwitches(WidgetRef ref, L10n l, List<ExtensionItem> items) => [
  for (final i in items)
    AppSwitchChipData(
      label: i.name,
      hint: i.paused ? l.extSwitchPaused(i.name) : l.extSwitchOn(i.name),
      icon: switch (i.paused ? i.toggle.off : i.toggle.on_) {
        '' => '🧩',
        final icon => icon,
      },
      dull: i.toggle.off == i.toggle.on_,
      color: switch (i.toggle.color) {
        final c? => parseColorHex(c),
        null => null,
      },
      words: i.toggle.words,
      on: !i.paused,
      onChanged: (on) => ref.read(extensionsProvider.notifier).pause(i.id, on: !on),
    ),
];

/// Those that have no room in the title bar.
Future<void> showExtensionSwitches(BuildContext context, List<AppSwitchChipData> switches, Offset at, L10n l) async {
  final picked = await showAppMenu<AppSwitchChipData>(context, at, [
    for (final s in switches)
      AppMenuItem(s, '${s.icon} ${s.label}', note: s.on ? l.extWorks : l.extPaused, selected: s.on),
  ]);
  picked?.onChanged(!picked.on);
}
