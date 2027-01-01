import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/voice_recorder.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../contacts/ui/person_avatar.dart';
import '../state/chats_state.dart';
import '../state/playback.dart';
import 'attachment_view.dart';
import 'spoken_row.dart';
import 'texts.dart';

/// Media, files, audio and links of a chat that has no card of a person or a
/// group: "Saved messages" and channels.
Future<void> showRoomMediaDialog(BuildContext context, WidgetRef ref, RoomItem room) {
  final l = L10n.of(context);
  final parent = room.channel?.parent;
  final under = room.kind == RoomKind.saved
      ? l.chatSavedHint
      : (parent == null ? null : ref.read(clientProvider)?.room(roomId: parent)?.title);
  return showAppDialog<void>(
    context,
    title: l.chatMediaTitle,
    width: 560,
    content: (_) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (room.kind == RoomKind.channel)
              AppAvatar.icon(room.channel?.voice == true ? AppIcons.voiceChannel : AppIcons.channel, size: 56)
            else
              RoomAvatar(room: room, title: roomTitle(room, l), size: 56),
            const AppGap.m(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.title(roomTitle(room, l), maxLines: 2),
                  if (under != null) AppText.muted(under, maxLines: 1),
                ],
              ),
            ),
          ],
        ),
        const AppGap.l(),
        SharedMedia(roomId: room.roomId),
      ],
    ),
    actions: (ctx) => [AppButton(label: l.close, onPressed: () => Navigator.of(ctx).pop())],
  );
}

enum _Kind { media, files, audio, voice, links }

/// Tabs "Media", "Files", "Audio", "Voice", "Links" of one chat. Taken from the same
/// timeline; "Look further back" loads what is deeper in history.
class SharedMedia extends ConsumerStatefulWidget {
  const SharedMedia({super.key, required this.roomId});

  final String roomId;

  @override
  ConsumerState<SharedMedia> createState() => _SharedMediaState();
}

/// Somebody's words: a voice or a video message.
bool _spoken(Attachment a) => isVoiceName(a.name) || isVideoNote(a);

class _SharedMediaState extends ConsumerState<SharedMedia> {
  _Kind _kind = _Kind.media;

  /// How many timeline pages one press loads.
  static const _pages = 5;

  Future<void> _more() async {
    for (var i = 0; i < _pages && mounted; i++) {
      if (ref.read(timelineProvider(widget.roomId)).value?.hasMore != true) return;
      await ref.read(timelineProvider(widget.roomId).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final timeline = ref.watch(timelineProvider(widget.roomId)).value;
    final items = [
      for (final i in timeline?.items.reversed ?? const <TimelineItem>[])
        if (i.kind == ItemKind.message && i.ttl == null && i.sticker == null) i,
    ];
    final files = [
      for (final i in items)
        for (final a in i.attachments)
          if (switch (_kind) {
            _Kind.voice => _spoken(a),
            _ when _spoken(a) => false,
            _Kind.media => isImage(a) || isVideo(a),
            _Kind.audio => isAudio(a),
            _Kind.files => !isImage(a) && !isVideo(a) && !isAudio(a),
            _Kind.links => false,
          })
            (i, a),
    ];
    final links = [
      if (_kind == _Kind.links)
        for (final i in items)
          for (final url in messageLinks(i)) (i, url),
    ];
    String when(TimelineItem i) => '${i.senderName} · ${formatDay(i.ts, l)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSegmented<_Kind>(
          expand: true,
          // Five do not fit on a phone.
          scroll: context.tokens.touch,
          segments: [
            AppSegment(_Kind.media, l.sharedMedia),
            AppSegment(_Kind.files, l.sharedFiles),
            AppSegment(_Kind.audio, l.sharedAudio),
            AppSegment(_Kind.voice, l.sharedVoice),
            AppSegment(_Kind.links, l.sharedLinks),
          ],
          value: _kind,
          onChanged: (v) => setState(() => _kind = v),
        ),
        const AppGap.m(),
        if (files.isEmpty && links.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: AppText.muted(l.sharedEmpty, align: TextAlign.center),
          )
        else if (_kind == _Kind.media)
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final (_, a) in files)
                SizedBox.square(
                  key: ValueKey(a.uri),
                  dimension: 120,
                  child: isImage(a)
                      ? AttachmentThumb(attachment: a, onTap: () => openGallery(context, ref, widget.roomId, a))
                      : AppPreviewTile(
                          label: a.name,
                          selected: false,
                          icon: AppIcons.video,
                          onTap: () => openAttachment(context, ref, a),
                        ),
                ),
            ],
          )
        else if (_kind == _Kind.voice)
          for (final (i, a) in files)
            SpokenRow(
              key: ValueKey(i.id),
              item: PlaybackItem(roomId: widget.roomId, eventId: i.id, attachment: a, sender: i.senderName),
              ts: i.ts,
            )
        else ...[
          for (final (i, a) in files)
            AppListTile(
              dense: true,
              leading: AppIcon(isAudio(a) ? AppIcons.play : AppIcons.file),
              title: a.name,
              subtitle: '${formatSize(a.size.toInt(), l)} · ${when(i)}',
              onTap: () => openAttachment(context, ref, a),
              trailing: AttachmentSaveButton(attachment: a),
            ),
          for (final (i, url) in links)
            AppListTile(
              dense: true,
              leading: const AppIcon(AppIcons.link),
              title: url,
              subtitle: when(i),
              onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).ignore(),
            ),
        ],
        if (timeline?.hasMore ?? false) ...[
          const AppGap.s(),
          Align(
            child: AppButton(
              label: l.sharedMore,
              variant: AppButtonVariant.ghost,
              busy: timeline!.loadingMore,
              onPressed: _more,
            ),
          ),
        ],
      ],
    );
  }
}
