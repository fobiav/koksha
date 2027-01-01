import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../contacts/ui/person_avatar.dart';

/// Who read a message and when. The server is asked when a menu or a list needs
/// it, once for all of them. People who hide read receipts are not here.
final _readersProvider = FutureProvider.autoDispose.family<List<ReaderItem>, ({String roomId, String eventId})>(
  (ref, m) async =>
      await ref.watch(clientProvider)?.readers(roomId: m.roomId, eventId: m.eventId) ?? const <ReaderItem>[],
  retry: (_, _) => null,
);

final _reactorsProvider = FutureProvider.autoDispose.family<List<ReactorItem>, String>(
  (ref, eventId) async => await ref.watch(clientProvider)?.reactors(eventId: eventId) ?? const <ReactorItem>[],
  retry: (_, _) => null,
);

/// How many have read a message; nothing until it is known.
class ReadersCount extends ConsumerWidget {
  const ReadersCount({super.key, required this.roomId, required this.eventId});

  final String roomId;
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readers = ref.watch(_readersProvider((roomId: roomId, eventId: eventId))).value;
    return readers == null ? const SizedBox.shrink() : AppLine('${readers.length}');
  }
}

class ReadersList extends ConsumerWidget {
  const ReadersList({super.key, required this.roomId, required this.eventId});

  final String roomId;
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _People(
    of: ref.watch(_readersProvider((roomId: roomId, eventId: eventId))),
    none: L10n.of(context).readersNone,
    row: (r) => (address: r.address, name: r.name, at: r.at, emoji: null),
  );
}

class ReactorsList extends ConsumerWidget {
  const ReactorsList({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _People(
    of: ref.watch(_reactorsProvider(eventId)),
    none: '',
    row: (r) => (address: r.address, name: r.name, at: r.at, emoji: r.key),
  );
}

class _People<T> extends StatelessWidget {
  const _People({required this.of, required this.none, required this.row});

  final AsyncValue<List<T>> of;

  /// Said instead of an empty list.
  final String none;
  final ({String address, String name, int? at, String? emoji}) Function(T) row;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l = L10n.of(context);
    Widget said(String text) => Padding(padding: EdgeInsets.all(t.space.s), child: AppText.muted(text));
    return switch (of) {
      AsyncValue(:final value?) when value.isEmpty => said(none),
      AsyncValue(:final value?) => ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 360),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            for (final p in value.map(row))
              AppListTile(
                dense: true,
                leading: PersonAvatar(address: p.address, name: p.name, size: 32, dot: false),
                title: p.name,
                subtitle: p.at == null ? null : formatHappened(p.at!, l),
                trailing: p.emoji == null ? null : AppLine.emoji(p.emoji!, style: t.text.heading),
              ),
          ],
        ),
      ),
      AsyncValue(:final error?) => said(describeError(error, l)),
      _ => Padding(
        padding: EdgeInsets.all(t.space.s),
        child: const Center(child: AppSpinner()),
      ),
    };
  }
}

/// In the menu of an own message to one person: when it was read.
class MessageReadLine extends ConsumerWidget {
  const MessageReadLine({super.key, required this.roomId, required this.item});

  final String roomId;
  final TimelineItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l = L10n.of(context);
    final at = item.read
        ? ref.watch(_readersProvider((roomId: roomId, eventId: item.id))).value?.firstOrNull?.at
        : null;
    return Row(
      spacing: t.space.s,
      children: [
        Icon(
          item.read ? AppIcons.readByOthers : AppIcons.sent,
          size: t.sizes.iconS,
          color: item.read ? t.colors.accent : t.colors.textMuted,
        ),
        Expanded(
          child: AppText.muted(
            !item.read
                ? l.msgNotRead
                : at == null
                ? l.msgRead
                : l.msgReadAt(formatHappened(at, l)),
          ),
        ),
      ],
    );
  }
}
