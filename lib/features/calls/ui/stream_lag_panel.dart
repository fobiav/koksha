import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// The button of the panel on the tile of a stream.
AppTileTool lagTool(WidgetRef ref, L10n l) {
  final shown = ref.watch(lagShownProvider);
  return AppTileTool(
    icon: AppIcons.connection,
    tooltip: shown ? l.lagHide : l.lagShow,
    active: shown,
    onPressed: ref.read(lagShownProvider.notifier).toggle,
  );
}

/// Where the delay of a stream comes from; while I control the screen, also the delay of the
/// control.
class StreamLagPanel extends ConsumerWidget {
  const StreamLagPanel({super.key, required this.identity});

  final String identity;

  static String _label(LagStep step, StreamLag lag, L10n l) => switch (step) {
    LagStep.encoding => l.lagEncoding,
    LagStep.queue => l.lagQueue,
    LagStep.way => lag.direct ? l.lagWayDirect : l.lagWay,
    LagStep.buffer => l.lagBuffer,
    LagStep.decoding => l.lagDecoding,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final lag = ref.watch(streamLagProvider(identity)).value;
    final mine = ref.watch(
      activeCallProvider.select((c) => c?.participants.any((p) => p.local && p.identity == identity) ?? false),
    );
    final controlling = ref.watch(remoteControlProvider.select((s) => s.controlling == identity));
    if (lag == null) return AppLagPanel(groups: [AppLagGroup(l.lagTitle, '…', const [])]);
    String ms(double v) => l.statMs(v.round());
    String percent(double v) => l.statPercent(v.toStringAsFixed(1).replaceAll('.', l.decimalPoint));
    final total = lag.total;
    return AppLagPanel(
      groups: [
        AppLagGroup(mine ? l.lagMine : l.lagTitle, '≈ ${ms(total)}', [
          for (final MapEntry(key: step, value: time) in lag.steps.entries)
            AppLagRow(_label(step, lag, l), ms(time), part: total > 0 ? time / total : 0, hot: step == lag.slowest),
        ]),
        if (controlling)
          if (lag.control case final whole?)
            AppLagGroup(l.lagControl, '≈ ${ms(whole)}', [
              AppLagRow(l.lagInput, ms(lag.input! - lag.apps!), part: (lag.input! - lag.apps!) / whole),
              AppLagRow(l.lagApps, ms(lag.apps!), part: lag.apps! / whole, hot: lag.apps! >= 20),
              if (lag.doing case final doing?) AppLagRow(l.lagDoing, ms(doing), part: doing / whole),
              AppLagRow(l.lagBack, ms(total), part: total / whole),
              if (lag.inputLost case final lost?) AppLagRow(l.lagInputLost, percent(lost), hot: lost > 3),
            ]),
        AppLagGroup(l.lagPicture, '', [
          if (lag.video case final v?)
            AppLagRow(
              l.lagSize,
              ['${v.width}×${v.height}', l.statFps(v.fps), if (v.codec.isNotEmpty) v.codec].join(', '),
            ),
          if (lag.kbps case final kbps?)
            AppLagRow(l.lagSpeed, l.lagMbps((kbps / 1000).toStringAsFixed(1).replaceAll('.', l.decimalPoint))),
          if (lag.loss case final loss?) AppLagRow(l.statLoss, percent(loss), hot: loss > 3),
          if (lag.video?.freezes case final n? when n > 0) AppLagRow(l.lagFreezes, '$n', hot: true),
        ]),
      ],
      note: mine || lag.whole ? null : l.lagUnknown,
    );
  }
}
