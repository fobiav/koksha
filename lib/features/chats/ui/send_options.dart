// How to send a message: without sound, scheduled, disappearing (the menu of
// the "Send" button), and the window of own scheduled messages.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/chats_state.dart';

/// A choice in the send menu: how to send and, for a scheduled one, when (ms).
class SendChoice {
  const SendChoice(this.options, {this.sendAt, this.spoiler = false});

  final SendOptions options;
  final int? sendAt;

  /// The whole text under a spoiler.
  final bool spoiler;
}

enum _Mode { silent, schedule, spoiler, disappearing }

/// Lifetimes of disappearing messages, seconds.
const disappearPresets = [10, 30, 60, 300, 3600, 86399];

/// Menu of the "Send" button, above [button]. Disappearing ones only in a direct chat.
Future<SendChoice?> showSendMenu(BuildContext context, Rect button, {required bool dm, DateTime? now}) async {
  final l = L10n.of(context);
  final mode = await showAppMenuAbove<_Mode>(context, button, [
    AppMenuItem(_Mode.silent, l.sendSilent, icon: AppIcons.muted),
    AppMenuItem(_Mode.schedule, l.sendSchedule, icon: AppIcons.scheduleSend),
    AppMenuItem(_Mode.spoiler, l.sendSpoiler, icon: AppIcons.spoiler),
    if (dm) AppMenuItem(_Mode.disappearing, l.sendDisappearing, icon: AppIcons.disappearing),
  ]);
  if (mode == null || !context.mounted) return null;
  switch (mode) {
    case _Mode.silent:
      return const SendChoice(SendOptions(silent: true, spoiler: false));
    case _Mode.spoiler:
      return const SendChoice(SendOptions(silent: false, spoiler: false), spoiler: true);
    case _Mode.disappearing:
      final ttl = await pickTtl(context, button);
      return ttl == null ? null : SendChoice(SendOptions(silent: false, ttl: ttl, spoiler: false));
    case _Mode.schedule:
      final when = await pickSendTime(context, button, now: now);
      return when == null
          ? null
          : SendChoice(const SendOptions(silent: false, spoiler: false), sendAt: when.millisecondsSinceEpoch);
  }
}

/// How long after viewing it disappears: ready options or a custom time,
/// seconds.
Future<int?> pickTtl(BuildContext context, Rect button) async {
  final l = L10n.of(context);
  const custom = 0;
  final ttl = await showAppMenuAbove<int>(context, button, [
    for (final s in disappearPresets) AppMenuItem(s, formatTtl(s, l), icon: AppIcons.disappearing),
    AppMenuItem(custom, l.ttlCustom, icon: AppIcons.clock),
  ]);
  if (ttl != custom || !context.mounted) return ttl;
  final fields = [
    for (final v in const ['0', '0', '30']) TextEditingController(text: v),
  ];
  int total() {
    final [h, m, s] = [for (final f in fields) int.tryParse(f.text.trim()) ?? 0];
    return h * 3600 + m * 60 + s;
  }

  return showAppDialog<int>(
    context,
    owned: fields,
    title: l.ttlTitle,
    width: 380,
    content: (ctx) => ListenableBuilder(
      listenable: Listenable.merge(fields),
      builder: (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: ctx.tokens.space.m,
            children: [
              for (final (i, label) in [l.ttlHours, l.ttlMinutes, l.ttlSeconds].indexed)
                Expanded(
                  child: AppTextField(
                    controller: fields[i],
                    label: label,
                    keyboardType: TextInputType.number,
                    autofocus: i == 2,
                    onSubmitted: (_) {
                      if (ttlValid(total())) Navigator.of(ctx).pop(total());
                    },
                  ),
                ),
            ],
          ),
          const AppGap.s(),
          AppText.caption(ttlValid(total()) ? l.ttlHint(formatTtl(total(), l)) : l.ttlRange),
        ],
      ),
    ),
    actions: (ctx) => [
      AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
      AppButton(
        label: l.ttlDone,
        variant: AppButtonVariant.primary,
        onPressed: () {
          if (ttlValid(total())) Navigator.of(ctx).pop(total());
        },
      ),
    ],
  );
}

/// The server accepts from a second to a day.
bool ttlValid(int s) => s >= 1 && s <= 86399;

/// When to send a scheduled message: ready options or a custom time.
Future<DateTime?> pickSendTime(BuildContext context, Rect button, {DateTime? now}) async {
  final l = L10n.of(context);
  final n = now ?? DateTime.now();
  final tonight = DateTime(n.year, n.month, n.day, 20);
  final tomorrow = DateTime(n.year, n.month, n.day + 1, 9);
  final presets = <(DateTime?, String)>[
    (n.add(const Duration(hours: 1)), l.scheduleInHour),
    if (tonight.difference(n) > const Duration(minutes: 30)) (tonight, l.scheduleTonight),
    (tomorrow, l.scheduleTomorrow),
    (null, l.schedulePick),
  ];
  final i = await showAppMenuAbove<int>(context, button, [
    for (final (k, p) in presets.indexed) AppMenuItem(k, p.$2, icon: AppIcons.clock),
  ]);
  if (i == null || !context.mounted) return null;
  final preset = presets[i].$1;
  if (preset != null) return preset;
  final picked = await showAppDateTimePicker(
    context,
    title: l.pickTitle,
    initial: n.add(const Duration(hours: 1)),
    first: n,
    last: n.add(const Duration(days: 365)),
  );
  if (picked == null || !context.mounted) return null;
  if (picked.isBefore(DateTime.now().add(const Duration(seconds: 10)))) {
    showAppToast(context, l.scheduleInPast, tone: AppStatusTone.danger);
    return null;
  }
  return picked;
}

/// The window of own scheduled messages in the room: time, text, cancel.
Future<void> showScheduledDialog(BuildContext context, String roomId) {
  final l = L10n.of(context);
  return showAppDialog<void>(
    context,
    title: l.scheduledTitle,
    content: (_) => _ScheduledList(roomId: roomId),
    actions: (ctx) => [
      AppButton(label: l.close, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
    ],
  );
}

class _ScheduledList extends ConsumerWidget {
  const _ScheduledList({required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final async = ref.watch(scheduledProvider(roomId));
    final items = async.value ?? const <ScheduledItem>[];
    if (items.isEmpty && async.isLoading) return const Center(child: AppSpinner());
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in items)
          AppListTile(
            leading: const AppIcon(AppIcons.scheduleSend),
            title: s.text?.isNotEmpty == true ? s.text! : (s.hasAttachments ? l.msgFile : l.scheduledUnreadable),
            subtitle: l.scheduleDone(formatWhen(s.sendAt, l)),
            trailing: ScheduledButtons(
              roomId: roomId,
              id: s.id,
              onDone: items.length == 1 ? () => Navigator.of(context).pop() : null,
            ),
          ),
      ],
    );
  }
}

/// "Send now" and "Cancel" of a scheduled message.
class ScheduledButtons extends ConsumerWidget {
  const ScheduledButtons({super.key, required this.roomId, required this.id, this.onDone});

  final String roomId;
  final String id;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final scheduled = ref.read(scheduledProvider(roomId).notifier);
    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
        if (context.mounted) onDone?.call();
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        AppIconButton(
          icon: AppIcons.send,
          tooltip: l.scheduledSendNow,
          onPressed: () => run(() => scheduled.sendNow(id)),
        ),
        AppIconButton(
          icon: AppIcons.delete,
          tooltip: l.scheduledCancel,
          onPressed: () => run(() => scheduled.cancel(id)),
        ),
      ],
    );
  }
}

/// The strip above the message field: the nearest scheduled one; a press shows
/// all.
class ScheduledStrip extends ConsumerWidget {
  const ScheduledStrip({super.key, required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(scheduledProvider(roomId)).value ?? const <ScheduledItem>[];
    if (items.isEmpty) return const SizedBox.shrink();
    final l = L10n.of(context);
    final next = items.reduce((a, b) => a.sendAt <= b.sendAt ? a : b);
    final text = next.text?.isNotEmpty == true ? next.text! : (next.hasAttachments ? l.msgFile : l.scheduledUnreadable);
    return AppTooltip(
      message: l.scheduledCount(items.length),
      child: AppListTile(
        dense: true,
        leading: const AppIcon(AppIcons.scheduleSend, tone: AppIconTone.accent),
        title: text,
        subtitle: [
          l.scheduleDone(formatWhen(next.sendAt, l)),
          if (items.length > 1) l.scheduledMore(items.length - 1),
        ].join(' · '),
        trailing: ScheduledButtons(roomId: roomId, id: next.id),
        onTap: () => showScheduledDialog(context, roomId),
      ),
    );
  }
}
