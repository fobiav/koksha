import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/navigation.dart';
import '../../../core/calls/calls.dart';
import '../../../core/log.dart';
import '../../../core/messaging/connection.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/platform.dart';
import '../../../core/storage/downloads.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../reports/state/reports_state.dart';
import '../../reports/ui/report_dialog.dart';

/// Connection quality in words.
String linkQualityLabel(LinkQuality q, L10n l) => switch (q) {
  LinkQuality.excellent => l.qualityExcellent,
  LinkQuality.good => l.qualityGood,
  LinkQuality.poor => l.qualityPoor,
  LinkQuality.lost => l.qualityLost,
  LinkQuality.unknown => l.qualityUnknown,
};

/// Bars out of three; `null` if not known yet.
int? linkQualityLevel(LinkQuality q) => switch (q) {
  LinkQuality.excellent => 3,
  LinkQuality.good => 2,
  LinkQuality.poor => 1,
  LinkQuality.lost => 0,
  LinkQuality.unknown => null,
};

/// The "Connection" section: call and chat.
class ConnectionPanel extends ConsumerWidget {
  const ConnectionPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final inCall = ref.watch(activeCallProvider.select((c) => c != null));
    final stats = ref.watch(callStatsProvider).value;
    final ping = ref.watch(serverPingProvider).value;
    final link = ref.watch(linkStateProvider);
    final address = ref.watch(clientProvider)?.serverUrl();
    String ms(int? v) => v == null ? '—' : l.statMs(v);
    String video(VideoStats v) =>
        ['${v.width}×${v.height}', l.statFps(v.fps), if (v.codec.isNotEmpty) v.codec].join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.statVoice),
        const AppGap.xs(),
        if (!inCall)
          AppText.muted(l.statNoCall)
        else if (stats == null)
          AppText.muted(l.callConnecting)
        else ...[
          AppStatRow(l.statPing, ms(stats.ping), tone: _pingTone(stats.ping)),
          AppStatRow(l.statQuality, linkQualityLabel(stats.quality, l)),
          AppStatRow(
            l.statLoss,
            stats.loss == null ? '—' : l.statPercent(stats.loss!.toStringAsFixed(1)),
            tone: (stats.loss ?? 0) > 3 ? AppStatusTone.danger : null,
          ),
          AppStatRow(l.statJitter, ms(stats.jitter)),
          AppStatRow(l.statCodec, stats.codec ?? '—'),
          AppStatRow(l.statTraffic, l.statKbps(stats.sendKbps ?? 0, stats.receiveKbps ?? 0)),
          if (stats.videoOut case final v?) AppStatRow(l.statVideoOut, video(v)),
          if (stats.videoIn case final v?) AppStatRow(l.statVideoIn, video(v)),
        ],
        const AppGap.l(),
        AppText.section(l.statChat),
        const AppGap.xs(),
        AppStatRow(l.statPing, ms(ping), tone: _pingTone(ping)),
        AppStatRow(
          l.statState,
          link == LinkState.online ? l.statConnected : l.statReconnecting,
          tone: link == LinkState.online ? AppStatusTone.success : AppStatusTone.warning,
        ),
        if (address != null) AppStatRow(l.statServer, address),
        const AppGap.l(),
        AppText.section(l.helpTitle),
        AppSettingRow(
          title: l.reportTitle,
          description: l.reportRowHint,
          control: AppButton(label: l.reportOpen, icon: AppIcons.bug, onPressed: () => showReportDialog(context)),
        ),
        if (ref.watch(reportsAreMineProvider))
          AppSettingRow(
            title: l.reportsReceived,
            description: l.reportsReceivedHint,
            control: AppButton(
              label: l.reportsOpen,
              variant: AppButtonVariant.secondary,
              onPressed: () => ref.read(navigationProvider.notifier).open(AppSection.reports),
            ),
          ),
        if (isDesktop && appLog.file != null)
          AppSettingRow(
            title: l.logTitle,
            description: l.logHint,
            control: AppButton(
              label: l.logOpen,
              variant: AppButtonVariant.ghost,
              onPressed: () => revealFile(appLog.file!.path),
            ),
          ),
      ],
    );
  }

  static AppStatusTone? _pingTone(int? ms) => switch (ms) {
    null => null,
    > 250 => AppStatusTone.danger,
    > 120 => AppStatusTone.warning,
    _ => AppStatusTone.success,
  };
}
