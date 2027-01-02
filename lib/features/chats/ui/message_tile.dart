import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/calls/calls.dart';
import '../../../core/desktop/compact.dart';
import '../../../core/errors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/format.dart';
import '../../../core/messaging/avatars.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/messaging/p2p.dart';
import '../../../core/platform.dart';
import '../../../core/storage/downloads.dart';
import '../../../core/storage/saved_files.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../calls/ui/call_actions.dart';
import '../../contacts/ui/person_avatar.dart';
import '../../contacts/ui/person_card.dart';
import '../../contacts/ui/person_menu.dart';
import '../../extensions/ui/chat_parts.dart';
import '../../spaces/ui/space_invite_card.dart';
import '../state/chats_state.dart';
import '../state/clips.dart';
import '../state/playback.dart';
import '../state/stickers_state.dart';
import 'attachment_view.dart';
import 'dialogs.dart';
import 'emoji_picker.dart';
import 'message_people.dart';
import 'p2p_file_view.dart';
import 'pins.dart';
import 'selection_bar.dart';
import 'sticker_maker.dart';
import 'sticker_view.dart';
import 'texts.dart';
import 'video_note.dart';
import 'youtube_card.dart';

enum _Action {
  reply,
  pin,
  quote,
  forward,
  select,
  selectText,
  edit,
  copy,
  copySelected,
  copyImage,
  saveFile,
  revealFile,
  makeSticker,
  addPack,
  copySticker,
  favorite,
  readers,
  reactors,
  delete,
  deleteForMe,
  retry,
  discard,
}

/// An item of an extension in the message menu.
class _ExtensionAction {
  const _ExtensionAction(this.extension, this.action);

  final String extension;
  final String action;
}

/// A message or a service line of the timeline.
class MessageTile extends ConsumerWidget {
  const MessageTile({super.key, required this.item, required this.room, this.first = true, this.last = true});

  final TimelineItem item;
  final RoomItem? room;

  /// The first and the last in a bundle of consecutive messages from one
  /// person.
  final bool first;
  final bool last;

  bool get _isService => isServiceItem(item);

  bool _pinned(WidgetRef ref) => ref.read(pinsProvider(room?.roomId ?? '')).value?.any((p) => p.id == item.id) ?? false;

  /// A chat kept from the previous address can only be read.
  bool get _live => room == null || canWrite(room!);

  bool get _canDelete => _live && item.state == SendState.sent && canDeleteForAll(room, item);

  /// [file] is the attachment that was pressed.
  Future<void> _menu(BuildContext context, WidgetRef ref, Offset at, {Attachment? file}) async {
    final l = L10n.of(context);
    final c = ref.read(clientProvider);
    if (c == null || room == null) return;
    final roomId = room!.roomId;
    final sent = item.state == SendState.sent;
    final isMessage = item.kind == ItemKind.message;
    final selected = ref.read(selectedTextProvider(roomId));
    final pinned = _pinned(ref);
    final closed = isClosed(item);
    // A disappearing one is neither saved nor copied.
    final keep = file != null && item.ttl == null;
    // Where it lies on this computer, if it does.
    final path = !isDesktop
        ? null
        : file != null
        ? ref.read(savedFilesProvider.notifier).find(file.sha256)?.path
        : item.p2P == null
        ? null
        : switch (ref.read(p2pTransferProvider(item.p2P!.id))) {
            final tr? when tr.state == P2pState.ready || tr.state == P2pState.seeding => tr.path,
            _ => null,
          };
    final quote = selected?.eventId == item.id ? selected!.text : null;
    final told = [
      if (sent && isMessage && _live && item.mine && room!.kind == RoomKind.dm)
        AppMenuItem<Object>.child(MessageReadLine(roomId: roomId, item: item)),
      if (sent && isMessage && _live && (room!.kind == RoomKind.group || room!.kind == RoomKind.channel))
        AppMenuItem<Object>(
          _Action.readers,
          l.msgReaders,
          icon: AppIcons.readByOthers,
          aside: ReadersCount(roomId: roomId, eventId: item.id),
          beside: ReadersList(roomId: roomId, eventId: item.id),
        ),
      if (item.reactions.isNotEmpty)
        AppMenuItem<Object>(
          _Action.reactors,
          l.msgReactions,
          icon: AppIcons.emoji,
          aside: AppLine('${item.reactions.fold(0, (n, r) => n + r.count)}'),
          beside: ReactorsList(eventId: item.id),
        ),
    ];
    final choice = await showAppMenu<Object>(context, at, [
      ...told,
      if (told.isNotEmpty) const AppMenuItem.divider(),
      if (sent && isMessage && _live) AppMenuItem(_Action.reply, l.msgReply, icon: AppIcons.reply),
      if (sent && isMessage && _live && quote != null)
        AppMenuItem(_Action.quote, l.msgReplyQuote, icon: AppIcons.quote),
      if (sent && isMessage && item.ttl == null && item.p2P == null)
        AppMenuItem(_Action.forward, l.msgForward, icon: AppIcons.forward),
      if (sent && !_isService) AppMenuItem(_Action.select, l.msgSelect, icon: AppIcons.select),
      if (_live && canEdit(item)) AppMenuItem(_Action.edit, l.msgEdit, icon: AppIcons.edit),
      if (sent && isMessage && item.ttl == null && _live && canPin(room))
        AppMenuItem(_Action.pin, pinned ? l.msgUnpin : l.msgPin, icon: AppIcons.pin),
      if (isMessage && quote != null && !closed)
        AppMenuItem(_Action.copySelected, l.msgCopySelected, icon: AppIcons.copy),
      if (isMessage && item.text.isNotEmpty && !closed) AppMenuItem(_Action.copy, l.msgCopy, icon: AppIcons.copy),
      // With a mouse the text is selected right in the message.
      if (context.tokens.touch && isMessage && item.text.isNotEmpty && !closed)
        AppMenuItem(_Action.selectText, l.msgSelectText, icon: AppIcons.quote),
      if (keep && isImage(file)) AppMenuItem(_Action.copyImage, l.imageCopy, icon: AppIcons.image),
      if (keep) AppMenuItem(_Action.saveFile, l.fileSaveAs, icon: AppIcons.download),
      if (path != null) AppMenuItem(_Action.revealFile, l.fileReveal, icon: AppIcons.folder),
      if (keep && isImage(file)) AppMenuItem(_Action.makeSticker, l.stickerMake, icon: AppIcons.sticker),
      if (_sticker case (_, final s)?)
        AppMenuItem(
          _Action.favorite,
          ref.read(favoriteStickersProvider.notifier).contains(s.file.sha256)
              ? l.stickerFavoriteRemove
              : l.stickerFavoriteAdd,
          icon: AppIcons.favorite,
        ),
      if (item.sticker != null && item.attachments.isNotEmpty)
        AppMenuItem(_Action.copySticker, l.stickerCopy, icon: AppIcons.stickerAdd),
      if (item.sticker case final st? when !st.added)
        AppMenuItem(_Action.addPack, l.stickerAddPack(st.pack.name), icon: AppIcons.sticker),
      if (sent && isMessage && item.ttl == null)
        for (final e in ref.read(extensionsProvider).running)
          for (final a in e.actions)
            AppMenuItem(
              _ExtensionAction(e.id, a.id),
              '${a.icon.isEmpty ? e.icon : a.icon} ${a.title}'.trim(),
              icon: AppIcons.extension,
            ),
      if (item.state == SendState.failed) AppMenuItem(_Action.retry, l.msgRetry, icon: AppIcons.retry),
      if (!sent || _canDelete || !item.mine) const AppMenuItem.divider(),
      if (!sent) AppMenuItem(_Action.discard, l.msgDiscard, icon: AppIcons.delete, danger: true),
      if (sent && !item.mine) AppMenuItem(_Action.deleteForMe, l.msgDeleteForMe, icon: AppIcons.delete, danger: true),
      if (_canDelete)
        AppMenuItem(_Action.delete, item.mine ? l.msgDelete : l.msgDeleteForAll, icon: AppIcons.delete, danger: true),
    ], header: sent && isMessage ? _QuickReactions(onPicked: (r) => Navigator.of(context).pop(r)) : null);
    if (!context.mounted || choice == null) return;
    try {
      switch (choice) {
        case _ExtensionAction(:final extension, :final action):
          if (!ref.read(extensionsProvider.notifier).action(c, extension, action, item.id)) {
            showAppToast(context, l.extActionRefused);
          }
        case _moreReactions:
          await _pickReaction(context, ref, c);
        case final String key:
          await _toggleReaction(ref, c, key);
        case _Action.reply:
          ref.read(composerProvider(roomId).notifier).reply(item);
        case _Action.pin:
          await pinMessage(context, ref, roomId, item.id, !pinned);
        case _Action.quote:
          ref.read(composerProvider(roomId).notifier).reply(item, quote: quote);
        case _Action.forward:
          await showForwardDialog(context, ref, [item.id]);
        case _Action.select:
          ref.read(messageSelectionProvider(roomId).notifier).toggle(item.id);
        case _Action.selectText:
          await showAppDialog<void>(
            context,
            title: l.msgSelectText,
            content: (_) => AppRichText(messageParts(item), selectable: true),
          );
        case _Action.edit:
          ref.read(composerProvider(roomId).notifier).edit(item);
        case _Action.copyImage:
          await copyAttachmentImage(context, ref, file!);
        case _Action.saveFile:
          await saveAttachment(context, ref, file!);
        case _Action.revealFile:
          await revealFile(path!);
        case _Action.makeSticker:
          final image = await cachedAttachment(ref, file!);
          final bytes = await image.readAsBytes();
          if (context.mounted) await showStickerMaker(context, ref, image: bytes);
        case _Action.copySticker:
          await showStickerCopy(context, ref, item.attachments.first, item.sticker!.emoji);
        case _Action.favorite:
          final (pack, sticker) = _sticker!;
          await toggleFavoriteSticker(context, ref, pack, sticker);
        case _Action.readers:
          await _showPeople(context, l.msgReaders, ReadersList(roomId: roomId, eventId: item.id));
        case _Action.reactors:
          await _showPeople(context, l.msgReactions, ReactorsList(eventId: item.id));
        case _Action.addPack:
          await showStickerPackPreview(context, ref, item.sticker!, roomId: _live ? roomId : null);
        case _Action.copySelected:
          await Clipboard.setData(ClipboardData(text: quote!));
        case _Action.copy:
          await Clipboard.setData(ClipboardData(text: messagePlain(item)));
        case _Action.delete:
          await ref.read(timelineProvider(roomId).notifier).delete([item.id]);
        case _Action.deleteForMe:
          await ref.read(timelineProvider(roomId).notifier).delete([item.id], forMe: true);
        case _Action.retry:
          c.retrySend(txnId: item.id);
        case _Action.discard:
          c.discardPending(txnId: item.id);
      }
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  /// What is beside the item of the menu, for a finger.
  Future<void> _showPeople(BuildContext context, String title, Widget people) =>
      showAppDialog<void>(context, title: title, width: 400, content: (_) => people);

  (StickerPackRef, Sticker)? get _sticker => switch ((item.sticker, item.attachments.firstOrNull)) {
    (final st?, final file?) => (st.pack, Sticker(id: st.id, emoji: st.emoji, file: file)),
    _ => null,
  };

  Future<void> _toggleReaction(WidgetRef ref, KokshaClient c, String key) async {
    await c.toggleReaction(roomId: room!.roomId, eventId: item.id, key: key);
    // Taken off, it is not one of the used.
    if (!item.reactions.any((r) => r.mine && r.key == key)) ref.read(recentReactionsProvider.notifier).use(key);
  }

  /// Any reaction from the full emoji set.
  Future<void> _pickReaction(BuildContext context, WidgetRef ref, KokshaClient c) async {
    final l = L10n.of(context);
    final key = await showAppDialog<String>(
      context,
      title: l.msgReact,
      content: (ctx) => SizedBox(
        height: 360,
        child: EmojiPicker(recent: recentReactionsProvider, onPicked: (e) => Navigator.of(ctx).pop(e)),
      ),
    );
    if (key != null) await _toggleReaction(ref, c, key);
  }

  /// The button at the corner of the message under the mouse: [key], `null` is any other.
  Future<void> _react(BuildContext context, WidgetRef ref, String? key) async {
    final c = ref.read(clientProvider);
    if (c == null || room == null) return;
    try {
      if (key == null) return await _pickReaction(context, ref, c);
      await _toggleReaction(ref, c, key);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    if (item.call case final log?) {
      return AppMessageRow(
        first: true,
        last: true,
        style: AppMessageStyle.bubbles,
        selecting: ref.watch(messageSelectionProvider(room?.roomId ?? '').select((s) => s.isNotEmpty)),
        selectable: false,
        sideTime: formatTime(item.ts),
        mine: item.mine,
        avatar: t.touch ? null : PersonAvatar(address: log.by, name: log.byName, size: 36, dot: false),
        child: AppBubble(
          mine: item.mine,
          first: true,
          last: true,
          child: AppCallLog(
            title: callLogTitle(log, l),
            note: [formatTime(item.ts), if (!log.missed) callDuration(log.duration, l)].join(' · '),
            missed: log.missed,
            again: l.callLogAgain,
            onAgain: room == null || ref.watch(activeCallProvider.select((c) => c?.roomId)) == room!.roomId
                ? null
                : () => callRoom(context, ref, room!),
          ),
        ),
      );
    }
    // In a direct chat and "Saved messages" nobody comes or leaves.
    if (item.kind == ItemKind.member && (room?.kind == RoomKind.saved || room?.kind == RoomKind.dm)) {
      return const SizedBox.shrink();
    }
    if (_isService) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: t.space.s),
        child: Center(child: AppText.caption(serviceText(item, l), align: TextAlign.center)),
      );
    }

    final roomId = room?.roomId ?? '';
    final selection = ref.watch(messageSelectionProvider(roomId));
    final selecting = selection.isNotEmpty;
    final picked = selection.contains(item.id);
    final flat = room?.kind == RoomKind.channel;
    final saved = room?.kind == RoomKind.saved;
    final group = room?.kind.shared ?? false;
    // The card takes the place of a link sent alone.
    final onlyInvite = item.spaceInvite?.alone ?? false;
    final parts = item.kind == ItemKind.message && item.spans.isNotEmpty && !onlyInvite ? messageParts(item) : null;
    final hasText = item.kind != ItemKind.message || parts != null;
    final closed = isClosed(item);
    final bigEmoji = parts != null && item.attachments.isEmpty && isEmojiOnly(messagePlain(item));
    final tapToSelect = selecting && item.state == SendState.sent
        ? () => ref.read(messageSelectionProvider(roomId).notifier).toggle(item.id)
        : null;

    // On a phone, as in Telegram: a long press selects, avatars are only of
    // others and only where there are several of them.
    final hold = t.touch && !selecting && item.state == SendState.sent
        ? () => ref.read(messageSelectionProvider(roomId).notifier).toggle(item.id)
        : null;
    final faces = !t.touch || flat || (group && !item.mine);

    void personMenu(Offset at) =>
        showPersonMenu(context, ref, address: item.sender, name: item.senderName, at: at, room: room);

    final content = closed
        ? <Widget>[
            AppHiddenMessage(
              title: l.msgDisappearing,
              hint: l.msgOpenHidden(formatTtl(item.ttl!, l)),
              onOpen: () async {
                try {
                  await ref.read(clientProvider)?.messageViewed(roomId: roomId, eventId: item.id);
                } catch (e) {
                  if (context.mounted) showError(context, e);
                }
              },
            ),
          ]
        : null;
    // A video message needs no bubble: the time is on its picture.
    final note = !closed && item.attachments.length == 1 && showsVideoNote(ref, item.attachments.single);
    // A clip that plays here is larger.
    final clip =
        item.youtube.isNotEmpty &&
        ref.watch(clipProvider.select((c) => c != null && !c.corner && c.item.eventId == item.id));
    final broad =
        (t.touch || ref.watch(compactProvider).on) &&
        (clip || (note && ref.watch(playbackProvider.select((p) => p?.item.eventId == item.id))));
    final sender = group && !flat && first && !item.mine
        ? AppSenderName(
            item.senderName,
            color: ref.watch(personColorProvider(item.sender)),
            onTap: selecting ? null : personMenu,
          )
        : null;
    // Over a video message it is in one line with the buttons, unless something lies between them.
    final beside = note && item.forwarded == null && item.via == null && item.reply == null;
    final noted = ref.watch(extensionsProvider.select((s) => !s.asking && s.notes[item.id] != null));
    final body =
        content ??
        <Widget>[
          if (!beside) ?sender,
          if (item.forwarded case final f?)
            Padding(
              padding: EdgeInsets.only(bottom: t.space.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(AppIcons.forward, size: 16),
                  const SizedBox(width: 4),
                  Flexible(
                    child: AppBubbleText(
                      f.from.isEmpty ? l.msgForwardedHidden : l.msgForwardedFrom(f.fromName),
                      small: true,
                      italic: true,
                    ),
                  ),
                ],
              ),
            ),
          if (item.via case final via?) AppBubbleText(l.extVia(via), small: true, italic: true, muted: true),
          if (item.reply case final r?)
            AppBubbleQuote(
              onTap: r.deleted || r.earlier ? null : () => ref.read(jumpProvider(roomId).notifier).go(r.eventId),
              title: r.senderName,
              text: _replyText(r, l),
              italic: r.quoted || r.deleted || r.earlier,
              titleColor: item.mine && !flat ? null : t.colors.link,
            ),
          if (item.sticker case final st?)
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => showStickerPackPreview(context, ref, st, roomId: _live && room != null ? roomId : null),
                child: Semantics(
                  button: true,
                  label: st.emoji ?? st.pack.name,
                  child: item.attachments.isEmpty
                      ? const AppIcon(AppIcons.sticker)
                      : StickerImage(file: item.attachments.first, size: 160),
                ),
              ),
            )
          else
            for (final a in item.attachments)
              Padding(
                padding: EdgeInsets.symmetric(vertical: t.space.xs),
                child: AttachmentView(
                  attachment: a,
                  roomId: roomId,
                  item: item,
                  corner: note && !flat ? _Meta(item: item, roomId: roomId, time: true, onPicture: true) : null,
                  name: beside ? sender : null,
                  onMenu: selecting || hold != null ? null : (at) => _menu(context, ref, at, file: a),
                ),
              ),
          if (item.p2P case final f?)
            Padding(
              padding: EdgeInsets.symmetric(vertical: t.space.xs),
              child: P2pFileView(file: f, item: item, roomId: roomId),
            ),
          for (final id in item.youtube) YoutubeCard(item: (roomId: roomId, eventId: item.id, videoId: id)),
          if (item.spaceInvite case final i?) SpaceInviteView(invite: i, item: item),
          if (bigEmoji)
            AppBigEmoji.moving(messagePlain(item).trim())
          else if (parts != null)
            AppRichText(
              parts,
              selectable: !selecting && !t.touch,
              onSelectionChanged: (text) => ref.read(selectedTextProvider(roomId).notifier).set(item.id, text),
              onLink: (url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).ignore(),
              onPerson: selecting ? null : (address) => showPersonCard(context, ref, address),
            )
          else if (hasText)
            AppBubbleText(serviceText(item, l), italic: true, muted: true),
          if (noted) ExtensionNotes(item.id),
          if (item.reactions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final r in item.reactions)
                    AppTooltip(
                      message: r.users.map((u) => u.name).join(', '),
                      child: AppReactionChip(
                        emoji: r.key,
                        mine: r.mine,
                        count: r.count > r.users.length ? r.count : null,
                        faces: [
                          if (r.count <= r.users.length)
                            for (final u in r.users)
                              PersonAvatar(address: u.address, name: u.name, size: 16, dot: false),
                        ],
                        onTap: () => _react(context, ref, r.key),
                      ),
                    ),
                ],
              ),
            ),
        ];

    final reactable = _live && item.state == SendState.sent && item.kind == ItemKind.message;
    final reactions = ref.watch(quickReactionsProvider);
    final meta = _Meta(item: item, roomId: roomId, time: !flat);
    final bubble = AppBubbleContent(
      meta: note && !flat ? const SizedBox.shrink() : meta,
      endsWithText: parts != null && item.reactions.isEmpty && !noted && !closed && !bigEmoji,
      inline: item.reactions.isNotEmpty,
      children: body,
    );
    return AppMessageRow(
      style: flat ? AppMessageStyle.flat : AppMessageStyle.bubbles,
      first: first,
      last: last,
      wide: saved,
      broad: broad,
      selecting: selecting,
      selected: picked,
      selectable: item.state == SendState.sent,
      called: item.mentionsMe,
      sideTime: formatTime(item.ts),
      mine: item.mine,
      onHold: hold,
      onReply: reactable && !selecting ? () => ref.read(composerProvider(roomId).notifier).reply(item) : null,
      avatar: !faces
          ? null
          : AppHover(
              circle: true,
              onTap: item.mine || selecting ? tapToSelect : () => showPersonCard(context, ref, item.sender),
              onMenu: selecting ? null : personMenu,
              child: PersonAvatar(address: item.sender, name: item.senderName, size: flat ? 40 : 36, dot: false),
            ),
      hoverAction: reactable
          ? ({required down}) => AppReactionButton(
              down: down,
              emojis: reactions,
              onPicked: (key) => _react(context, ref, key),
              moreTooltip: l.msgReactMore,
              onMore: () => _react(context, ref, null),
            )
          : null,
      hoverSize: (closed: AppReactionButton.small, open: AppReactionButton.sizeOf(reactions.length)),
      onTap: tapToSelect,
      onMenu: (at) => selecting
          ? SelectedMessages(ref, room!).menu(context, at, item)
          : _menu(context, ref, at, file: t.touch && item.sticker == null ? item.attachments.singleOrNull : null),
      child: AppFeelSpot(
        id: item.id,
        child: flat
            ? DefaultTextStyle.merge(
                style: t.text.body,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (first)
                      AppMessageHead(
                        name: item.senderName,
                        time: formatTime(item.ts),
                        color: ref.watch(personColorProvider(item.sender)),
                        onTap: selecting ? null : personMenu,
                      ),
                    bubble,
                  ],
                ),
              )
            : item.sticker != null ||
                  (note && parts == null) ||
                  (bigEmoji && item.reply == null && item.forwarded == null)
            ? bubble
            : AppBubble(
                mine: item.mine,
                first: first,
                last: last,
                maxWidth: clip ? AppClipCard.large + 2 * t.space.m : AppBubble.width,
                child: bubble,
              ),
      ),
    );
  }
}

/// The value of "Other reactions" in the quick row.
const _moreReactions = '+';

class _QuickReactions extends ConsumerWidget {
  const _QuickReactions({required this.onPicked});

  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      for (final r in ref.watch(quickReactionsProvider)) AppEmojiButton(emoji: r, onTap: () => onPicked(r)),
      AppIconButton(
        icon: AppIcons.add,
        tooltip: L10n.of(context).msgReactMore,
        onPressed: () => onPicked(_moreReactions),
      ),
    ],
  );
}

/// Time, ticks, "edited", the disappearing timer: in the corner of the message.
class _Meta extends ConsumerWidget {
  const _Meta({required this.item, required this.roomId, required this.time, this.onPicture = false});

  final TimelineItem item;
  final String roomId;

  /// Show the time (in channels it is in the header of the bundle).
  final bool time;

  /// Of the colour of what it is written on.
  final bool onPicture;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final pinned = ref.watch(pinsProvider(roomId).select((p) => p.value?.any((i) => i.id == item.id) ?? false));
    final color = onPicture
        ? DefaultTextStyle.of(context).style.color!
        : item.mine && time
        ? t.colors.bubbleMetaMine
        : t.colors.bubbleMeta;
    final style = t.text.meta.copyWith(color: color);
    return IconTheme.merge(
      data: IconThemeData(color: color),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (item.ttl != null && item.kind == ItemKind.message) DisappearTimer(item: item, roomId: roomId),
          if (item.silent && item.mine) AppTooltip(message: l.msgSilent, child: const Icon(AppIcons.muted, size: 16)),
          if (pinned) AppTooltip(message: l.msgPinned, child: const Icon(AppIcons.pin, size: 16)),
          if (item.edited) AppLine(l.msgEdited, style: style),
          if (time) AppLine(formatTime(item.ts), style: style),
          if (item.state == SendState.sending) const Icon(AppIcons.clock, size: 16),
          if (time && item.mine && item.state == SendState.sent && item.kind == ItemKind.message)
            AppTooltip(
              message: item.read ? l.msgRead : l.msgDelivered,
              child: Icon(
                item.read ? AppIcons.readByOthers : AppIcons.sent,
                size: 16,
                color: item.read && !onPicture ? t.colors.read : null,
              ),
            ),
          if (item.state == SendState.failed) AppLine(l.msgFailed, style: style.copyWith(color: t.colors.danger)),
        ],
      ),
    );
  }
}

/// The badge of a disappearing message: a countdown after opening, the lifetime
/// before it.
class DisappearTimer extends ConsumerStatefulWidget {
  const DisappearTimer({super.key, required this.item, required this.roomId});

  final TimelineItem item;
  final String roomId;

  @override
  ConsumerState<DisappearTimer> createState() => _DisappearTimerState();
}

class _DisappearTimerState extends ConsumerState<DisappearTimer> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.item.expiresAt != null && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final i = widget.item;
    final left = i.expiresAt == null ? null : i.expiresAt! - DateTime.now().millisecondsSinceEpoch;
    final label = left != null ? (left > 0 ? formatCountdown(left) : l.msgDisappeared) : formatTtl(i.ttl ?? 0, l);
    final hint = left != null
        ? l.msgDisappearsIn(formatCountdown(left.clamp(0, 1 << 40)))
        : l.msgDisappearsAfter(formatTtl(i.ttl ?? 0, l));
    return AppTooltip(
      message: hint,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.disappearing, size: 16),
          const SizedBox(width: 2),
          AppBubbleText(label, small: true, muted: true),
        ],
      ),
    );
  }
}

String _replyText(ReplyPreview r, L10n l) {
  if (r.deleted) return l.msgRedacted;
  if (r.disappearing) return l.msgDisappearing;
  if (r.quoted) return l.quoted(r.text ?? '');
  return r.text ?? (r.earlier ? l.msgEarlier : l.msgWaiting);
}
