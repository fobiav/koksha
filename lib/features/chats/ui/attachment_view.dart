import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/clipboard.dart';
import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/media/video.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/open_file.dart';
import '../../../core/platform.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/speech.dart';
import '../../../core/storage/downloads.dart';
import '../../../core/storage/file_cache.dart';
import '../../../core/storage/saved_files.dart';
import '../../../core/voice_recorder.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../state/chats_state.dart';
import 'saved_toast.dart';
import 'texts.dart';

Future<File> cachedAttachment(WidgetRef ref, Attachment a) => ref.read(attachmentFileProvider)(a);

bool isImage(Attachment a) => a.mime.startsWith('image/');

/// Call recordings used to be sent without the sound type.
bool isAudio(Attachment a) =>
    a.mime.startsWith('audio/') || (a.mime == 'application/octet-stream' && a.name.toLowerCase().endsWith('.m4a'));

bool isVideo(Attachment a) => a.mime.startsWith('video/');

/// Save an attachment to "Downloads".
Future<void> saveAttachment(BuildContext context, WidgetRef ref, Attachment a) async {
  try {
    final src = await cachedAttachment(ref, a);
    final dest = await freeDownload(a.name);
    await src.copy(dest.path);
    if (!context.mounted) return;
    ref.read(savedFilesProvider.notifier).remember(a.sha256, dest.path);
    showSavedToast(context, dest.path);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Show the saved attachment in its folder.
Future<void> revealAttachment(BuildContext context, WidgetRef ref, Attachment a) async {
  if (ref.read(savedFilesProvider.notifier).find(a.sha256) case final file?) return revealFile(file.path);
  // It is not there any more: "Save" is back.
  showAppToast(context, L10n.of(context).fileGone);
}

/// "Save", and after that "Show in folder" (on a phone there is no folder to show).
class AttachmentSaveButton extends ConsumerWidget {
  const AttachmentSaveButton({super.key, required this.attachment, this.onSave});

  final Attachment attachment;

  /// Instead of plain saving: the place shows that it is busy.
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    if (isDesktop && ref.watch(savedPathProvider(attachment.sha256)) != null) {
      return AppIconButton(
        icon: AppIcons.folder,
        tooltip: l.fileReveal,
        onPressed: () => revealAttachment(context, ref, attachment),
      );
    }
    return AppIconButton(
      icon: AppIcons.download,
      tooltip: l.fileSave,
      onPressed: onSave ?? () => saveAttachment(context, ref, attachment),
    );
  }
}

/// The attachment as a file under its own name in a temporary folder: by the
/// extension the system knows how to open and play it.
Future<File> namedAttachment(WidgetRef ref, Attachment a) async {
  final src = await cachedAttachment(ref, a);
  final open = (await ref.read(fileCacheProvider.future)).openDir ?? (await getTemporaryDirectory()).path;
  final dir = Directory('$open${Platform.pathSeparator}${a.sha256}');
  await dir.create(recursive: true);
  final dest = File('${dir.path}${Platform.pathSeparator}${safeFileName(a.name)}');
  if (!dest.existsSync()) await src.copy(dest.path);
  return dest;
}

/// Copy a picture to the clipboard.
Future<void> copyAttachmentImage(BuildContext context, WidgetRef ref, Attachment a) async {
  final l = L10n.of(context);
  try {
    final file = await cachedAttachment(ref, a);
    final ok = await ref.read(clipboardProvider).setImage(await file.readAsBytes());
    if (!context.mounted) return;
    showAppToast(
      context,
      ok ? l.imageCopied : l.imageCopyFailed,
      tone: ok ? AppStatusTone.success : AppStatusTone.danger,
    );
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Open an attachment with a system program (documents; video where the app
/// cannot play it).
Future<void> openAttachment(BuildContext context, WidgetRef ref, Attachment a) async {
  try {
    // The saved one, so that changes made in it stay with the person.
    final saved = isDesktop ? ref.read(savedFilesProvider.notifier).find(a.sha256) : null;
    final file = saved ?? await namedAttachment(ref, a);
    await openFile(file.path, mime: a.mime);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// Pictures and videos of the chat in timeline order (for paging in the
/// viewer). Closed disappearing ones and spoilers are not included.
List<Attachment> chatGallery(WidgetRef ref, String roomId) => [
  for (final item in ref.read(timelineProvider(roomId)).value?.items ?? const <TimelineItem>[])
    if (item.kind == ItemKind.message && !item.spoiler && !isClosed(item) && item.sticker == null)
      for (final a in item.attachments)
        if (isImage(a) || (isVideo(a) && ref.read(videoBackendProvider).supported)) a,
];

/// Full-screen viewer paging through the pictures and videos of the chat.
void openGallery(BuildContext context, WidgetRef ref, String roomId, Attachment start) {
  final l = L10n.of(context);
  var list = chatGallery(ref, roomId);
  var index = list.indexWhere((a) => a.uri == start.uri);
  if (index < 0) {
    list = [start];
    index = 0;
  }
  showAppLightbox(
    context,
    count: list.length,
    initial: index,
    closeTooltip: l.close,
    counter: (i) => l.galleryCounter(i + 1, list.length),
    actions: (i) => [
      if (isImage(list[i]))
        AppLightboxAction(
          icon: AppIcons.copy,
          tooltip: l.imageCopy,
          onPressed: () => copyAttachmentImage(context, ref, list[i]),
        ),
      AppLightboxAction(
        icon: AppIcons.download,
        tooltip: l.fileSave,
        onPressed: () => saveAttachment(context, ref, list[i]),
      ),
    ],
    itemBuilder: (_, i) => isVideo(list[i]) ? _FullVideo(attachment: list[i]) : _FullImage(attachment: list[i]),
  );
}

class _FullImage extends ConsumerStatefulWidget {
  const _FullImage({required this.attachment});

  final Attachment attachment;

  @override
  ConsumerState<_FullImage> createState() => _FullImageState();
}

class _FullImageState extends ConsumerState<_FullImage> {
  late final Future<File> _file = cachedAttachment(ref, widget.attachment);

  @override
  Widget build(BuildContext context) => FutureBuilder<File>(
    future: _file,
    builder: (context, snap) => switch (snap) {
      AsyncSnapshot(:final data?) => Image.file(data, fit: BoxFit.contain),
      AsyncSnapshot(hasError: true) => AppText.muted(L10n.of(context).fileUnavailable),
      _ => const AppSpinner(),
    },
  );
}

class _FullVideo extends StatelessWidget {
  const _FullVideo({required this.attachment});

  final Attachment attachment;

  @override
  Widget build(BuildContext context) => VideoView(
    file: (ref) => namedAttachment(ref, attachment),
    autoplay: true,
    maxSize: const Size(double.infinity, double.infinity),
    fallback: AppText.muted(L10n.of(context).fileUnavailable),
  );
}

/// An attached picture as a square (shared media of the chat).
class AttachmentThumb extends ConsumerStatefulWidget {
  const AttachmentThumb({super.key, required this.attachment, required this.onTap});

  final Attachment attachment;
  final VoidCallback onTap;

  @override
  ConsumerState<AttachmentThumb> createState() => _AttachmentThumbState();
}

class _AttachmentThumbState extends ConsumerState<AttachmentThumb> {
  late final Future<File> _file = cachedAttachment(ref, widget.attachment);

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    child: GestureDetector(
      onTap: widget.onTap,
      child: FutureBuilder<File>(
        future: _file,
        builder: (context, snap) => switch (snap) {
          AsyncSnapshot(:final data?) => Image.file(data, fit: BoxFit.cover, cacheWidth: 240),
          AsyncSnapshot(hasError: true) => const Center(child: AppIcon(AppIcons.warning, tone: AppIconTone.muted)),
          _ => const Center(child: AppSpinner()),
        },
      ),
    ),
  );
}

/// An attachment: a picture (a press opens the viewer), sound as a player,
/// video in place (where the system can), the rest as a row with "Open" and
/// "Save".
class AttachmentView extends ConsumerStatefulWidget {
  const AttachmentView({super.key, required this.attachment, required this.roomId, this.spoiler = false, this.onMenu});

  final Attachment attachment;
  final String roomId;

  /// A picture or video is blurred until pressed.
  final bool spoiler;

  /// The menu of the file.
  final void Function(Offset at)? onMenu;

  @override
  ConsumerState<AttachmentView> createState() => _AttachmentViewState();
}

class _AttachmentViewState extends ConsumerState<AttachmentView> {
  Future<File>? _image;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (isImage(widget.attachment)) _image = cachedAttachment(ref, widget.attachment);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    await action();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final a = widget.attachment;
    if (_image != null) {
      return _covered(
        FutureBuilder<File>(
          future: _image,
          builder: (context, snap) => switch (snap) {
            // No light under the mouse: a picture is seen as it is.
            AsyncSnapshot(:final data?) => MouseRegion(
              cursor: SystemMouseCursors.click,
              child: AppMenuArea(
                onMenu: widget.onMenu,
                child: GestureDetector(
                  onTap: () => openGallery(context, ref, widget.roomId, a),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280, maxWidth: 400),
                    child: Image.file(data, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
            AsyncSnapshot(hasError: true) => AppBubbleText(l.fileUnavailable, italic: true, muted: true),
            _ => const SizedBox(width: 120, height: 80, child: Center(child: AppSpinner())),
          },
        ),
      );
    }
    if (isAudio(a)) {
      return AppMenuArea(
        onMenu: widget.onMenu,
        child: AudioAttachment(attachment: a),
      );
    }
    final row = AppMenuArea(onMenu: widget.onMenu, child: _row(context, a, l));
    if (!isVideo(a) || !ref.read(videoBackendProvider).supported) return row;
    return _covered(
      AppMenuArea(
        onMenu: widget.onMenu,
        child: VideoView(
          file: (ref) => namedAttachment(ref, a),
          preload: a.size.toInt() <= _videoAutoLoad,
          fallback: row,
          onExpand: () => openGallery(context, ref, widget.roomId, a),
        ),
      ),
    );
  }

  Widget _covered(Widget child) =>
      widget.spoiler ? AppSpoiler(hint: L10n.of(context).spoilerHint, child: child) : child;

  Widget _row(BuildContext context, Attachment a, L10n l) {
    final size = formatSize(a.size.toInt(), l);
    final saved = ref.watch(savedPathProvider(a.sha256)) != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(isVideo(a) ? AppIcons.video : AppIcons.file, size: 24),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppBubbleText(a.name),
              AppBubbleText(saved ? l.fileSavedSize(size) : size, small: true, muted: true),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (_busy)
          const AppSpinner(size: 18)
        else ...[
          AppIconButton(
            icon: AppIcons.openExternal,
            tooltip: l.fileOpen,
            onPressed: () => _run(() => openAttachment(context, ref, a)),
          ),
          const AppGap.xs(),
          AttachmentSaveButton(attachment: a, onSave: () => _run(() => saveAttachment(context, ref, a))),
        ],
      ],
    );
  }
}

/// Clips up to this size are downloaded at once to show the first frame.
const _videoAutoLoad = 15 * 1024 * 1024;

/// Video inside the app.
class VideoView extends ConsumerStatefulWidget {
  const VideoView({
    super.key,
    required this.file,
    this.preload = true,
    required this.fallback,
    this.onExpand,
    this.autoplay = false,
    this.maxSize = const Size(400, 280),
  });

  /// Where the clip is (a sent one is downloaded first).
  final Future<File> Function(WidgetRef ref) file;

  /// Show the first frame at once; otherwise the file is taken on a press.
  final bool preload;

  /// Instead of a clip the system cannot read.
  final Widget fallback;
  final VoidCallback? onExpand;
  final bool autoplay;
  final Size maxSize;

  @override
  ConsumerState<VideoView> createState() => _VideoViewState();
}

class _VideoViewState extends ConsumerState<VideoView> {
  VideoPlayback? _video;
  bool _loading = false;
  bool _broken = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoplay) {
      _toggle();
    } else if (widget.preload) {
      _load();
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _loading = true;
    VideoPlayback? video;
    try {
      final file = await widget.file(ref);
      if (!mounted) return;
      // On a scaled monitor there are more pixels than the size on the screen.
      final limit = widget.maxSize * MediaQuery.devicePixelRatioOf(context);
      video = await VideoPlayback.open(
        ref.read(videoBackendProvider),
        file.path,
        limit: Size(min(1920, limit.width), min(1080, limit.height)),
      );
    } catch (_) {
      // No connection or file: the row with buttons remains.
    }
    if (!mounted) return video?.dispose();
    setState(() {
      _video = video;
      _broken = video == null;
      _loading = false;
    });
  }

  Future<void> _toggle() async {
    if (_video == null) {
      if (_loading) return;
      final loading = _load();
      if (!widget.autoplay) setState(() {});
      await loading;
    }
    if (!mounted || _video == null) return;
    setState(() => _started = true);
    await _video!.toggle();
  }

  void _expand() {
    _video?.pause();
    widget.onExpand!();
  }

  @override
  Widget build(BuildContext context) {
    if (_broken) return widget.fallback;
    final l = L10n.of(context);
    final v = _video;
    Widget view() => AppVideoPlayer(
      frame: v?.frame,
      playing: v?.playing ?? false,
      position: v?.position ?? Duration.zero,
      duration: v?.duration ?? Duration.zero,
      volume: v?.volume ?? 1,
      busy: _loading,
      started: _started,
      onToggle: _toggle,
      onSeek: (d) => v?.seek(d),
      onVolume: (x) => v?.setVolume(x),
      onExpand: widget.onExpand == null ? null : _expand,
      playTooltip: l.audioPlay,
      pauseTooltip: l.audioPause,
      volumeTooltip: l.videoSound,
      expandTooltip: l.videoExpand,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxSize.width, maxHeight: widget.maxSize.height),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(context.tokens.radii.m),
        child: AspectRatio(
          aspectRatio: v?.aspect ?? 16 / 9,
          child: v == null ? view() : ListenableBuilder(listenable: v, builder: (_, _) => view()),
        ),
      ),
    );
  }
}

/// A sound attachment: the file is decrypted on the first press of "Play". One
/// attachment plays at a time: a new one stops the previous.
class AudioAttachment extends ConsumerStatefulWidget {
  const AudioAttachment({super.key, required this.attachment});

  final Attachment attachment;

  @override
  ConsumerState<AudioAttachment> createState() => _AudioAttachmentState();
}

/// The player that is playing now (so a second one stops the first).
_AudioAttachmentState? _playing;

class _AudioAttachmentState extends ConsumerState<AudioAttachment> {
  AudioPlayer? _player;
  final _subs = <StreamSubscription<Object?>>[];
  bool _loading = false;
  bool _saving = false;
  bool _isPlaying = false;
  Duration _pos = Duration.zero;
  Duration? _dur;

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player?.dispose();
    if (identical(_playing, this)) _playing = null;
    super.dispose();
  }

  Future<AudioPlayer?> _ensure() async {
    if (_player != null) return _player;
    setState(() => _loading = true);
    try {
      // With the extension: the system tells the format by it.
      final file = await namedAttachment(ref, widget.attachment);
      final p = AudioPlayer();
      _subs
        ..add(p.onPositionChanged.listen((d) => mounted ? setState(() => _pos = d) : null))
        ..add(p.onDurationChanged.listen((d) => mounted ? setState(() => _dur = d) : null))
        ..add(
          p.onPlayerStateChanged.listen((s) => mounted ? setState(() => _isPlaying = s == PlayerState.playing) : null),
        )
        ..add(p.onPlayerComplete.listen((_) => mounted ? setState(() => _pos = Duration.zero) : null));
      // By default the file is let go at the end, and it could not be played
      // again.
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setSourceDeviceFile(file.path);
      _player = p;
      return p;
    } catch (e) {
      if (mounted) showError(context, e);
      return null;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle() async {
    final p = await _ensure();
    if (p == null) return;
    if (_isPlaying) {
      await p.pause();
    } else {
      if (!identical(_playing, this)) await _playing?._player?.pause();
      _playing = this;
      await p.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    if (isVoiceName(widget.attachment.name)) return _voice(l);
    return AppAudioPlayer(
      title: widget.attachment.name,
      playing: _isPlaying,
      position: _pos,
      duration: _dur,
      busy: _loading,
      playTooltip: l.audioPlay,
      pauseTooltip: l.audioPause,
      onToggle: _toggle,
      onSeek: (d) => _player?.seek(d),
      trailing: SizedBox.square(
        dimension: context.tokens.sizes.row,
        child: Center(
          child: _saving
              ? const AppSpinner(size: 18)
              : AttachmentSaveButton(attachment: widget.attachment, onSave: _save),
        ),
      ),
    );
  }

  /// A voice message: saved from its menu, its text is under the wave.
  Widget _voice(L10n l) {
    final a = widget.attachment;
    final wave = ref.watch(voiceWaveProvider(a)).value;
    final text = ref.watch(voiceTextProvider(a));
    final model = ref.watch(speechProvider);
    if (watchSetting(ref, showVoiceTextSetting)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(voiceTextProvider(a).notifier).showAtOnce();
      });
    }
    final size = ref.read(speechCoreProvider).size;
    return AppVoiceMessage(
      playing: _isPlaying,
      busy: _loading,
      position: _pos,
      duration: _dur ?? (wave == null ? null : Duration(milliseconds: wave.millis)),
      levels: wave?.levels,
      playTooltip: l.audioPlay,
      pauseTooltip: l.audioPause,
      onToggle: _toggle,
      onSeek: _seek,
      textLabel: text.shown ? l.voiceTextHide : l.voiceTextShow,
      onText: text.busy ? null : () => _toggleText(a),
      loading: switch (model.done) {
        final done? when text.busy => (done / size, l.speechDownloading(formatSize(done, l), formatSize(size, l))),
        _ => null,
      },
      reading: text.busy ? l.voiceTextReading : null,
      text: !text.shown
          ? null
          : text.text!.isEmpty
          ? l.voiceTextNone
          : text.text,
    );
  }

  Future<void> _toggleText(Attachment a) async {
    try {
      await ref.read(voiceTextProvider(a).notifier).toggle();
    } on CoreError catch (e) {
      if (!mounted) return;
      if (e.kind != CoreErrorKind.network) return showError(context, e);
      showAppToast(context, L10n.of(context).speechDownloadFailed, tone: AppStatusTone.danger);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  /// A place in the wave, pressed before the message was played too.
  Future<void> _seek(Duration to) async => (await _ensure())?.seek(to);

  Future<void> _save() async {
    setState(() => _saving = true);
    await saveAttachment(context, ref, widget.attachment);
    if (mounted) setState(() => _saving = false);
  }
}
