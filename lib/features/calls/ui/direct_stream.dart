import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Both sides of a direct stream learn the IP address of each other. `null`: closed without an
/// answer.
Future<bool?> _ask(BuildContext context, {required String title, required String text}) {
  final l = L10n.of(context);
  return showAppDialog<bool>(
    context,
    title: title,
    content: (_) => AppText(text),
    actions: (ctx) => [
      AppButton(label: l.directServer, onPressed: () => Navigator.of(ctx).pop(false)),
      AppButton(label: l.directWay, variant: AppButtonVariant.primary, onPressed: () => Navigator.of(ctx).pop(true)),
    ],
  );
}

/// Before the own streams go directly among people who may not know each other.
Future<bool> confirmDirectStream(BuildContext context, ScreenQuality quality) async {
  final l = L10n.of(context);
  final speed = (quality.bitrate / 1000000).round();
  return await _ask(context, title: l.directShareTitle, text: l.directShareText(speed)) ?? false;
}

/// Watch someone's stream; asks once in a call whether it may come directly, if that was not agreed
/// to in the settings.
Future<void> watchStream(BuildContext context, WidgetRef ref, String identity, ScreenWatch mode) async {
  final ctl = ref.read(activeCallProvider.notifier);
  if (mode != ScreenWatch.off && ctl.asksDirect(identity)) {
    final l = L10n.of(context);
    final name = ref.read(activeCallProvider)?.nameOf(identity) ?? '';
    final yes = await _ask(context, title: l.directWatchTitle, text: l.directWatchText(name));
    // Closed without an answer: nothing was asked for.
    if (yes == null) return;
    ctl.answerDirect(yes);
  }
  await ctl.watchScreen(identity, mode);
}
