import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/messaging/connection.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Load of the home server: processor, memory, disk, people.
class ServerLoadView extends ConsumerWidget {
  const ServerLoadView({super.key});

  static const _gb = 1 << 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final s = ref.watch(serverLoadProvider).value;
    String size(BigInt v) => formatSize(v.toInt(), l);
    final up = Duration(seconds: s?.uptime.toInt() ?? 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s == null)
          AppText.muted(l.statLoading)
        else ...[
          AppStatRow(l.statUptime, l.statUptimeValue(up.inDays, up.inHours % 24, up.inMinutes % 60)),
          AppStatRow(
            l.statCpu,
            l.statPercent(s.cpu.round().toString()),
            tone: s.cpu > 80
                ? AppStatusTone.danger
                : s.cpu > 50
                ? AppStatusTone.warning
                : AppStatusTone.success,
          ),
          AppStatRow(
            l.statMemory,
            l.statOf(size(s.memUsed), size(s.memTotal)),
            tone: s.memUsed.toDouble() > s.memTotal.toDouble() * 0.9 ? AppStatusTone.danger : null,
          ),
          AppStatRow(l.statMemoryApp, size(s.memApp)),
          AppStatRow(
            l.statDisk,
            l.statOf(size(s.diskFree), size(s.diskTotal)),
            tone: s.diskFree.toInt() < _gb ? AppStatusTone.danger : null,
          ),
          AppStatRow(l.statFiles, size(s.uploads)),
          AppStatRow(l.statOnline, '${s.online} / ${s.inCalls}'),
          AppStatRow(l.statUsers, '${s.users} / ${s.messages}'),
        ],
      ],
    );
  }
}
