// Video messages: what is seen of one that does not play, whether the one that
// plays is on the screen, and the recording of a new one over its chat.

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/media/video.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/storage/file_cache.dart';
import 'playback.dart';

/// The first frame of a video message and its length; `null`: the system cannot
/// read it.
final videoNoteLookProvider = FutureProvider.autoDispose.family<({ui.Image frame, Duration duration})?, Attachment>((
  ref,
  a,
) async {
  final backend = ref.watch(videoBackendProvider);
  final file = await ref.watch(namedFileProvider)(a);
  if (!ref.mounted) return null;
  final look = await VideoPlayback.look(backend, file.path, videoNoteSize);
  if (look == null) return null;
  if (!ref.mounted) {
    look.frame.dispose();
    return null;
  }
  ref.onDispose(look.frame.dispose);
  return look;
}, retry: (_, _) => null);

/// The video messages that play and are seen where they are shown, by the
/// places that show them; one seen nowhere goes on in the corner.
class SeenVideoNotes extends Notifier<Map<Object, PlaybackItem>> {
  @override
  Map<Object, PlaybackItem> build() => const {};

  void set(PlaybackItem item, Object place, {required bool seen}) {
    // A message may go after the whole app.
    if (!ref.mounted || seen == (state[place] == item)) return;
    state = {
      for (final MapEntry(:key, :value) in state.entries)
        if (key != place) key: value,
      if (seen) place: item,
    };
  }
}

final seenVideoNotesProvider = NotifierProvider<SeenVideoNotes, Map<Object, PlaybackItem>>(SeenVideoNotes.new);

@immutable
class VideoNoteDraft {
  const VideoNoteDraft({this.open = false, this.ready});

  /// The camera is over the chat.
  final bool open;

  /// Recorded and to be sent.
  final String? ready;
}

/// The recording of a video message in a chat.
class VideoNoteDrafts extends Notifier<VideoNoteDraft> {
  @override
  VideoNoteDraft build() => const VideoNoteDraft();

  void open() => state = const VideoNoteDraft(open: true);
  void close() => state = const VideoNoteDraft();
  void send(String path) => state = VideoNoteDraft(ready: path);
}

final videoNoteDraftProvider = NotifierProvider.autoDispose.family<VideoNoteDrafts, VideoNoteDraft, String>(
  (_) => VideoNoteDrafts(),
);
