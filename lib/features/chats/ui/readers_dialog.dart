import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../contacts/ui/person_avatar.dart';

/// Who read the message and when (groups and channels). People who hide read
/// receipts are not here.
Future<void> showReadersDialog(BuildContext context, WidgetRef ref, String roomId, TimelineItem item) async {
  final c = ref.read(clientProvider);
  if (c == null) return;
  final l = L10n.of(context);
  final readers = c.readers(roomId: roomId, eventId: item.id);
  await showAppDialog<void>(
    context,
    title: l.msgReaders,
    width: 400,
    content: (ctx) => FutureBuilder<List<ReaderItem>>(
      future: readers,
      builder: (ctx, s) => switch (s) {
        AsyncSnapshot(:final data?) when data.isEmpty => AppText.muted(l.readersNone),
        AsyncSnapshot(:final data?) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in data)
              AppListTile(
                dense: true,
                leading: PersonAvatar(address: r.address, name: r.name, size: 32, dot: false),
                title: r.name,
                subtitle: r.at == null ? null : formatWhen(r.at!, l),
              ),
          ],
        ),
        AsyncSnapshot(:final error?) => AppText.muted(describeError(error, l)),
        _ => const Center(child: AppSpinner()),
      },
    ),
  );
}
