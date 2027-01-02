import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/reports_state.dart';

/// The way to the reports, only for the one who gets them.
class ReceivedReportsRow extends ConsumerWidget {
  const ReceivedReportsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(hasReportsProvider)) return const SizedBox.shrink();
    final l = L10n.of(context);
    return AppSettingRow(
      title: l.reportsReceived,
      description: l.reportsReceivedHint,
      control: AppButton(
        label: l.reportsOpen,
        variant: AppButtonVariant.secondary,
        onPressed: () => ref.read(navigationProvider.notifier).open(AppSection.reports),
      ),
    );
  }
}
