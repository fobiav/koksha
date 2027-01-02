// Chat texts assembled from data: chat title, previews, service lines.

import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/voice_recorder.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../state/playback.dart';

String roomTitle(RoomItem r, L10n l) => switch (r.kind) {
  RoomKind.saved => l.chatSaved,
  _ when r.title.isEmpty => l.chatUntitled,
  _ => r.title,
};

String _kindText(ItemKind k, L10n l) => switch (k) {
  ItemKind.waiting => l.msgWaiting,
  ItemKind.undecryptable => l.msgUndecryptable,
  ItemKind.redacted => l.msgRedacted,
  ItemKind.member => l.msgMemberChange,
  ItemKind.roomName => l.msgRoomRenamed,
  ItemKind.roomAvatar => l.msgRoomAvatar,
  ItemKind.unsupported => l.msgUnsupported,
  ItemKind.call => l.callLogTitle,
  ItemKind.message => '',
};

/// Preview of the last message in the chat list.
String lastPreview(RoomItem r, L10n l) {
  final last = r.last;
  if (last == null) return r.kind == RoomKind.saved ? l.chatSavedHint : l.chatEmpty;
  if (last.service case final item?) return serviceText(item, l);
  var text = last.kind == ItemKind.message ? (last.text ?? '') : _kindText(last.kind, l);
  if (last.kind == ItemKind.message && last.disappearing) text = l.msgDisappearing;
  if (last.kind == ItemKind.message && last.sticker) {
    text = [if (last.text?.isNotEmpty ?? false) last.text!, l.msgSticker].join(' ');
  }
  if (text.isEmpty && last.hasAttachments) text = l.msgFile;
  if (last.kind == ItemKind.message && last.mine && r.kind != RoomKind.saved) return l.previewMine(text);
  if (r.kind.shared && last.kind == ItemKind.message) return '${last.senderName}: $text';
  return text;
}

/// The line about joining, leaving, being removed.
String memberText(TimelineItem i, L10n l) {
  final who = i.memberName ?? i.memberUser ?? '';
  return switch (i.membership) {
    'join' => l.memberJoined(who),
    'invite' => l.memberInvited(who),
    'leave' => l.memberLeft(who),
    'kick' => l.memberKicked(who),
    _ => l.msgMemberChange,
  };
}

/// A service line in the centre of the timeline, not a message.
bool isServiceItem(TimelineItem i) =>
    i.kind == ItemKind.member ||
    i.kind == ItemKind.roomName ||
    i.kind == ItemKind.roomAvatar ||
    i.kind == ItemKind.call;

/// Text of a service line (not a message).
String serviceText(TimelineItem i, L10n l) => switch (i.kind) {
  ItemKind.member => memberText(i, l),
  ItemKind.roomName => l.roomRenamedTo(i.senderName, i.text),
  ItemKind.roomAvatar => l.roomAvatarBy(i.senderName),
  ItemKind.call when i.call != null => callLogTitle(i.call!, l),
  _ => _kindText(i.kind, l),
};

/// How the call ended.
String callLogTitle(CallLogItem c, L10n l) => switch (c) {
  CallLogItem(missed: true, mine: true) => l.callLogNoAnswer,
  CallLogItem(missed: true) => l.callLogMissed,
  CallLogItem(mine: true) => l.callLogOutgoing,
  CallLogItem(attended: true) => l.callLogIncoming,
  _ => l.callLogWithoutMe,
};

/// How long it lasted: "3 min 05 s".
String callDuration(int ms, L10n l) {
  final d = Duration(milliseconds: ms);
  final s = d.inSeconds % 60;
  if (d.inHours > 0) return l.durationHours(d.inHours, d.inMinutes % 60);
  return d.inMinutes > 0 ? l.durationMinutes(d.inMinutes, s) : l.durationSeconds(s);
}

/// "Typing…" under the chat title.
String typingText(List<String> users, RoomItem room, L10n l, String Function(String) name) {
  if (users.isEmpty) return '';
  if (room.kind == RoomKind.dm) return l.typingDm;
  if (users.length == 1) return l.typingOne(name(users.first));
  return l.typingMany(users.length);
}

/// Pieces of message text for [AppRichText].
List<AppTextPart> messageParts(TimelineItem i) => [
  for (final s in i.spans)
    for (final (text, link) in s.code || s.mention != null ? [(s.text, false)] : splitLinks(s.text))
      AppTextPart(
        text,
        bold: s.bold,
        italic: s.italic,
        underline: s.underline,
        strike: s.strike,
        code: s.code,
        spoiler: s.spoiler,
        link: link,
        call: switch (s.mention) {
          null => null,
          SpanMention(me: true) => AppTextCall.me,
          _ => AppTextCall.other,
        },
        person: s.mention?.user,
      ),
];

/// Characters after a link that do not belong to it.
final _urlTail = RegExp(r'[.,;:!?)\]»”]+$');
final _url = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);

/// Cuts text into "ordinary / link" pieces. A full stop or bracket at the end
/// is not part of the link.
List<(String, bool)> splitLinks(String text) {
  final out = <(String, bool)>[];
  var at = 0;
  for (final m in _url.allMatches(text)) {
    final url = m[0]!.replaceFirst(_urlTail, '');
    if (m.start > at) out.add((text.substring(at, m.start), false));
    out.add((url, true));
    at = m.start + url.length;
  }
  if (at < text.length || out.isEmpty) out.add((text.substring(at), false));
  return out;
}

/// Message text without markup markers (for copying).
String messagePlain(TimelineItem i) => i.spans.map((s) => s.text).join();

/// Several messages for the clipboard: "Name, 12:30" and the text, separated by
/// an empty line.
String messagesForClipboard(List<TimelineItem> items) => [
  for (final i in items)
    if (i.kind == ItemKind.message) '${i.senderName}, ${formatTime(i.ts)}\n${messagePlain(i)}',
].join('\n\n');

/// A message in one line (pinned ones).
String itemPreview(TimelineItem i, L10n l) {
  if (i.kind != ItemKind.message) return serviceText(i, l);
  final text = i.spans.map((s) => s.spoiler ? '▒▒▒' : s.text).join().replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.isNotEmpty) return text;
  if (i.sticker != null) return l.msgSticker;
  if (i.attachments.firstOrNull case final a?) {
    return isVideoNote(a)
        ? l.videoNote
        : isVoiceName(a.name)
        ? l.voiceMessage
        : a.name;
  }
  return i.p2P?.name ?? l.msgFile;
}

/// Links from the message text.
List<String> messageLinks(TimelineItem i) => [
  for (final m in _url.allMatches(messagePlain(i))) m[0]!.replaceFirst(_urlTail, ''),
];

/// An own message that can be edited.
bool canEdit(TimelineItem i) =>
    i.mine && i.state == SendState.sent && i.kind == ItemKind.message && i.sticker == null && i.p2P == null;

/// An own message, or any one when I am an admin of the group.
bool canDeleteForAll(RoomItem? room, TimelineItem i) =>
    i.kind != ItemKind.redacted && (i.mine || ((room?.kind.shared ?? false) && room!.myRole != Role.member));

// The check does not know Unicode properties.
// ignore: valid_regexps
final _pictographs = RegExp(r'\p{Extended_Pictographic}', unicode: true);
// ignore: valid_regexps
final _emojiRest = RegExp(r'[\p{Extended_Pictographic}\u{200D}\u{FE0F}\u{1F3FB}-\u{1F3FF}\s]', unicode: true);

/// One to three emoji without text are shown large.
bool isEmojiOnly(String text) {
  final t = text.trim();
  if (t.isEmpty || t.length > 30) return false;
  final n = _pictographs.allMatches(t).length;
  return n > 0 && n <= 3 && t.replaceAll(_emojiRest, '').isEmpty;
}

/// Whether messages can be written here.
bool canWrite(RoomItem room) => !room.archived && !room.peerDeleted;
