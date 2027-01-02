import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/calls/calls.dart';
import '../../../core/log.dart';
import '../../../core/media/sound_focus.dart';
import '../../../core/media/video.dart';
import '../../../core/platform.dart';
import '../../../core/settings/setting.dart';
import '../../../core/settings/settings_registry.dart';
import '../../../core/settings/settings_store.dart';
import '../../../core/video_recorder.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../calls/ui/camera_dialog.dart';
import '../state/playback.dart';
import '../state/video_notes.dart';

enum _Step { ready, recording, busy, look }

/// The recording of a video message over its chat: first only the own picture,
/// then the recording, then what came out, to watch before it is sent.
class VideoNoteStage extends ConsumerStatefulWidget {
  const VideoNoteStage({super.key, required this.roomId});

  final String roomId;

  @override
  ConsumerState<VideoNoteStage> createState() => _VideoNoteStageState();
}

class _VideoNoteStageState extends ConsumerState<VideoNoteStage> {
  late final CameraPreview _camera;
  late final VideoRecorder _recorder;
  late final SoundFocus _focus;
  final _keys = FocusNode();
  var _step = _Step.ready;

  final _clock = Stopwatch();
  Timer? _tick;

  String? _path;
  VideoPlayback? _video;
  bool _sent = false;

  VideoNoteDrafts get _draft => ref.read(videoNoteDraftProvider(widget.roomId).notifier);

  @override
  void initState() {
    super.initState();
    _camera = ref.read(cameraPreviewProvider)();
    _recorder = ref.read(videoRecorderProvider);
    _focus = ref.read(soundFocusProvider);
    // The message field gives the keys away.
    _keys.requestFocus();
  }

  @override
  void dispose() {
    _keys.dispose();
    _tick?.cancel();
    if (_step == _Step.recording) _recorder.cancel().ignore();
    _forget();
    super.dispose();
  }

  /// Closes the recorded clip, and deletes it unless it is sent.
  void _forget() {
    if (_video case final video?) {
      _focus.leave(video);
      video.dispose();
    }
    _video = null;
    if (_path case final path? when !_sent) deleteVideoNote(path).ignore();
    _path = null;
  }

  void _failed(Object e) {
    appLog.add('Video message', '$e');
    if (!mounted) return;
    showAppToast(context, L10n.of(context).videoNoteFailed, tone: AppStatusTone.danger);
    setState(() => _step = _Step.ready);
  }

  Future<void> _start() async {
    // It would be heard in the recording.
    _focus.hush();
    try {
      await _recorder.start(_camera, microphone: ref.read(settingsProvider.notifier).valueOf(microphoneSetting));
    } catch (e) {
      return _failed(e);
    }
    if (!mounted) return _recorder.cancel();
    _clock
      ..reset()
      ..start();
    _tick = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (_clock.elapsed >= videoNoteLimit) {
        _stop();
      } else {
        setState(() {});
      }
    });
    setState(() => _step = _Step.recording);
  }

  Future<void> _stop() async {
    if (_step != _Step.recording) return;
    _tick?.cancel();
    _clock.stop();
    setState(() => _step = _Step.busy);
    try {
      final path = await _recorder.stop();
      if (!mounted) return await deleteVideoNote(path);
      _path = path;
      final video = await VideoPlayback.open(ref.read(videoBackendProvider), path, limit: videoNoteSize);
      if (!mounted) {
        video?.dispose();
        return;
      }
      if (video == null) throw StateError('the recording cannot be read');
      setState(() {
        _video = video;
        _step = _Step.look;
      });
    } catch (e) {
      if (mounted) _forget();
      _failed(e);
    }
  }

  Future<void> _toggle() async {
    final video = _video!;
    if (!video.playing) _focus.take(video, () => video.pause().ignore());
    await video.toggle();
  }

  Future<void> _flip() async {
    await _camera.flip();
    if (mounted) setState(() {});
  }

  void _again() => setState(() {
    _forget();
    _step = _Step.ready;
  });

  void _send() {
    final path = _path!;
    _sent = true;
    _draft.send(path);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    return Focus(
      focusNode: _keys,
      onKeyEvent: (_, e) {
        if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
        _draft.close();
        return KeyEventResult.handled;
      },
      child: AppBack(
        onBack: _draft.close,
        child: AppVeil(
          child: LayoutBuilder(
            builder: (context, box) {
              final side = min(
                t.touch ? 326.0 : 400.0,
                min(box.maxWidth - 32, box.maxHeight - 176),
              ).clamp(120.0, 400.0);
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_video case final video?)
                    ListenableBuilder(listenable: video, builder: (_, _) => _watch(video, side, l))
                  else
                    CameraFeed(
                      preview: _camera,
                      cover: true,
                      builder: (_, picture, {required failed}) => _record(picture, side, l, failed: failed),
                    ),
                  const SizedBox(height: 24),
                  // No wider than the square; in a tiny window still wide enough for the buttons.
                  SizedBox(width: max(side, 240), child: _buttons(l)),
                  const SizedBox(height: 24),
                  AppLine(switch (_step) {
                    _Step.ready => l.videoNoteIdle,
                    _Step.recording || _Step.busy => l.videoNoteGoing,
                    _Step.look => l.videoNoteCheck,
                  }),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _record(Widget? picture, double side, L10n l, {required bool failed}) {
    final going = _step != _Step.ready;
    final limit = clockText(videoNoteLimit);
    return AppSquareVideo(
      side: side,
      picture: picture == null
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: AppLine(failed ? l.cameraFailed : l.cameraOpening, textAlign: TextAlign.center)),
            )
          : SizedBox.square(dimension: side, child: picture),
      busy: _step == _Step.busy,
      progress: going ? _clock.elapsedMilliseconds / videoNoteLimit.inMilliseconds : null,
      below: AppPicturePill.text(
        going ? '${clockText(_clock.elapsed)} / $limit' : l.videoNoteUpTo(limit),
        recording: going,
      ),
    );
  }

  Widget _watch(VideoPlayback video, double side, L10n l) {
    final total = video.duration;
    return AppSquareVideo(
      side: side,
      picture: AppSquareVideo.frame(video.frame),
      playing: video.playing,
      progress: total == Duration.zero ? 0 : video.position.inMicroseconds / total.inMicroseconds,
      tooltip: video.playing ? l.audioPause : l.audioPlay,
      onToggle: _toggle,
      onSeek: (v) => video.seek(total * v).ignore(),
      outside: const EdgeInsets.symmetric(horizontal: 12),
      below: AppPicturePill.text('${clockText(video.position)} / ${clockText(total)}'),
    );
  }

  Widget _buttons(L10n l) {
    final going = _step == _Step.recording || _step == _Step.busy;
    final leave = AppRoundButton(
      size: 48,
      icon: _step == _Step.ready ? AppIcons.close : AppIcons.delete,
      tone: _step == _Step.ready ? AppRoundTone.normal : AppRoundTone.danger,
      tooltip: _step == _Step.ready ? l.close : l.msgDelete,
      onPressed: _draft.close,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 24,
      children: [
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: leave),
        ),
        if (_step == _Step.look)
          AppRoundButton(
            size: AppRecordButton.size,
            icon: AppIcons.send,
            tone: AppRoundTone.accent,
            tooltip: l.composerSend,
            onPressed: _send,
          )
        else
          AppRecordButton(
            recording: going,
            tooltip: going ? l.videoNoteStop : l.videoNoteStart,
            onPressed: switch (_step) {
              _Step.ready => _start,
              _Step.recording => _stop,
              _ => null,
            },
          ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: switch (_step) {
              // A phone has two sides, the lenses are chosen by the system.
              _Step.ready when isAndroid => AppRoundButton(
                size: 48,
                icon: AppIcons.cameraFlip,
                tooltip: l.cameraFlip,
                onPressed: _flip,
              ),
              _Step.ready => DevicesOf(
                MediaKind.camera,
                builder: (cameras) => AppSelect<String>(
                  value: watchSetting(ref, cameraSetting),
                  options: cameras,
                  onChanged: (v) => ref.read(settingsProvider.notifier).set(cameraSetting, v),
                ),
              ),
              _Step.look => AppRoundButton(
                size: 48,
                icon: AppIcons.retry,
                tooltip: l.videoNoteAgain,
                onPressed: _again,
              ),
              _ => const SizedBox.shrink(),
            },
          ),
        ),
      ],
    );
  }
}
