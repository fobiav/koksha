import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/chats_state.dart';
import 'dialogs.dart';
import 'texts.dart';

/// Height of the chat header.
const chatHeaderHeight = 56.0;

enum _Batch { reply, copy, forward, toggle, delete, cancel }

/// Selected messages of the chat and what can be done with them. The actions
/// are shared by the header bar and the context menu.
class SelectedMessages {
  SelectedMessages(this.ref, this.room)
    : items = [
        for (final i in ref.read(timelineProvider(room.roomId)).value?.items ?? const <TimelineItem>[])
          if (ref.read(messageSelectionProvider(room.roomId)).contains(i.id)) i,
      ];

  final WidgetRef ref;
  final RoomItem room;
  final List<TimelineItem> items;

  MessageSelection get _selection => ref.read(messageSelectionProvider(room.roomId).notifier);

  List<TimelineItem> get _messages => items.where((i) => i.kind == ItemKind.message).toList();

  List<String> get _forwardable => [
    for (final m in _messages)
      if (m.ttl == null && m.p2P == null) m.id,
  ];

  bool get canCopy => _messages.isNotEmpty;
  bool get canForward => _forwardable.isNotEmpty;
  bool get canDelete => items.isNotEmpty;

  bool get _forAll => canWrite(room) && items.every((i) => canDeleteForAll(room, i));

  void cancel() => _selection.clear();

  Future<void> copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: messagesForClipboard(_messages)));
    cancel();
    if (context.mounted) showAppToast(context, L10n.of(context).msgCopied, tone: AppStatusTone.success);
  }

  Future<void> forward(BuildContext context) async {
    final selection = _selection;
    await showForwardDialog(context, ref, _forwardable);
    selection.clear();
  }

  Future<void> delete(BuildContext context) async {
    final l = L10n.of(context);
    final timeline = ref.read(timelineProvider(room.roomId).notifier);
    final selection = _selection;
    // Who loses the messages: everyone or only me.
    final forMe = await showAppDialog<bool>(
      context,
      title: l.msgDeleteSelected,
      content: (_) => AppText(l.msgSelectedCount(items.length)),
      actions: (ctx) => [
        AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
        AppButton(
          label: l.msgDeleteForMe,
          variant: _forAll ? AppButtonVariant.secondary : AppButtonVariant.danger,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
        if (_forAll)
          AppButton(
            label: l.msgDeleteForAll,
            variant: AppButtonVariant.danger,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
      ],
    );
    if (forMe == null) return;
    selection.clear();
    try {
      await timeline.delete([for (final i in items) i.id], forMe: forMe);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  /// The context menu while selecting; [item] is the message under the mouse.
  Future<void> menu(BuildContext context, Offset at, TimelineItem item) async {
    final l = L10n.of(context);
    final picked = items.any((i) => i.id == item.id);
    final sent = item.state == SendState.sent;
    final choice = await showAppMenu<_Batch>(context, at, [
      if (sent && item.kind == ItemKind.message) AppMenuItem(_Batch.reply, l.msgReply, icon: AppIcons.reply),
      if (canCopy) AppMenuItem(_Batch.copy, l.msgCopy, icon: AppIcons.copy),
      if (canForward) AppMenuItem(_Batch.forward, l.msgForward, icon: AppIcons.forward),
      if (sent) AppMenuItem(_Batch.toggle, picked ? l.msgUnselect : l.msgSelect, icon: AppIcons.select),
      AppMenuItem(_Batch.cancel, l.msgSelectCancel, icon: AppIcons.close),
      if (canDelete) ...[
        const AppMenuItem.divider(),
        AppMenuItem(_Batch.delete, l.msgDelete, icon: AppIcons.delete, danger: true),
      ],
    ]);
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _Batch.reply:
        ref.read(composerProvider(room.roomId).notifier).reply(item);
        cancel();
      case _Batch.copy:
        await copy(context);
      case _Batch.forward:
        await forward(context);
      case _Batch.toggle:
        _selection.toggle(item.id);
      case _Batch.cancel:
        cancel();
      case _Batch.delete:
        await delete(context);
    }
  }
}

/// Instead of the chat header (or under the call) while messages are selected: forward, delete,
/// cancel on the right (and Esc).
class SelectionBar extends ConsumerStatefulWidget {
  const SelectionBar({super.key, required this.room});

  final RoomItem room;

  @override
  ConsumerState<SelectionBar> createState() => _SelectionBarState();
}

class _SelectionBarState extends ConsumerState<SelectionBar> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Without focus in the chat Esc does not get here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// A phone: only icons fit.
  Widget _icons(BuildContext context, SelectedMessages selected, int count) {
    final l = L10n.of(context);
    final one = selected.items.length == 1 ? selected.items.single : null;
    final mode = ref.read(composerProvider(widget.room.roomId).notifier);
    void then(void Function(TimelineItem) act) {
      act(one!);
      selected.cancel();
    }

    return Row(
      spacing: 4,
      children: [
        AppIconButton(icon: AppIcons.close, tooltip: l.commonCancel, onPressed: selected.cancel),
        const AppGap.m(),
        Expanded(child: AppText.heading('$count', maxLines: 1)),
        if (one != null && one.kind == ItemKind.message && canWrite(widget.room)) ...[
          AppIconButton(icon: AppIcons.reply, tooltip: l.msgReply, onPressed: () => then(mode.reply)),
          if (canEdit(one)) AppIconButton(icon: AppIcons.edit, tooltip: l.msgEdit, onPressed: () => then(mode.edit)),
        ],
        if (selected.canCopy)
          AppIconButton(icon: AppIcons.copy, tooltip: l.msgCopy, onPressed: () => selected.copy(context)),
        if (selected.canForward)
          AppIconButton(icon: AppIcons.forward, tooltip: l.msgForward, onPressed: () => selected.forward(context)),
        if (selected.canDelete)
          AppIconButton(icon: AppIcons.delete, tooltip: l.msgDelete, onPressed: () => selected.delete(context)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final roomId = widget.room.roomId;
    final count = ref.watch(messageSelectionProvider(roomId)).length;
    ref.watch(timelineProvider(roomId));
    final selected = SelectedMessages(ref, widget.room);
    return AppBack(
      onBack: ref.read(messageSelectionProvider(roomId).notifier).clear,
      child: Focus(
        focusNode: _focus,
        child: Container(
          height: chatHeaderHeight,
          padding: EdgeInsets.symmetric(horizontal: t.touch ? 8 : t.space.l),
          decoration: BoxDecoration(
            color: t.colors.surface,
            border: Border(bottom: BorderSide(color: t.colors.border)),
          ),
          child: t.touch
              ? _icons(context, selected, count)
              : Row(
                  children: [
                    AppButtons(
                      children: [
                        AppButton(
                          label: l.msgForward,
                          icon: AppIcons.forward,
                          variant: AppButtonVariant.primary,
                          onPressed: selected.canForward ? () => selected.forward(context) : null,
                        ),
                        AppButton(
                          label: l.msgDelete,
                          icon: AppIcons.delete,
                          variant: AppButtonVariant.danger,
                          onPressed: selected.canDelete ? () => selected.delete(context) : null,
                        ),
                      ],
                    ),
                    const AppGap.m(),
                    Expanded(child: AppText.muted(l.msgSelectedCount(count), maxLines: 1)),
                    AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: selected.cancel),
                  ],
                ),
        ),
      ),
    );
  }
}
