import 'dart:async';

import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';

import '../log.dart';
import '../windows/native_windows.dart';

/// The own shared screen, only to see what the others see. Each frame is copied, sent to the video
/// card and the whole window is drawn anew, all of that on the computer that is busy with the stream
/// already, so only a few frames a second are shown.
class OwnScreen extends StatefulWidget {
  const OwnScreen({super.key, required this.track, this.over});

  final lk.VideoTrack track;

  /// Drawings exactly over the picture.
  final Widget? over;

  @override
  State<OwnScreen> createState() => _OwnScreenState();
}

class _OwnScreenState extends State<OwnScreen> {
  static const _pause = Duration(milliseconds: 100);
  static const _patience = Duration(seconds: 1);

  final _renderer = rtc.RTCVideoRenderer();

  /// A frame has come.
  Completer<void>? _frame;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _renderer
      ..onFirstFrameRendered = _came
      ..addListener(_resized);
    unawaited(_show());
  }

  void _came() {
    if (_frame case final f? when !f.isCompleted) f.complete();
  }

  /// The size comes with every attachment, and an empty one after it.
  void _resized() {
    final v = _renderer.value;
    final size = Size(v.width, v.height);
    if (size.isEmpty || size == _size || !mounted) return;
    setState(() => _size = size);
  }

  /// The picture stays on the screen after the track is taken away from it, so the track is given
  /// for one frame and taken away again.
  Future<void> _show() async {
    try {
      await _renderer.initialize();
      while (true) {
        if (!mounted) break;
        if (windowSeenAt(context)) {
          final frame = _frame = Completer();
          final track = widget.track;
          await _renderer.setSrcObject(stream: track.mediaStream, trackId: track.mediaStreamTrack.id);
          // There may be none: a window does not change or the track is being replaced by another.
          await frame.future.timeout(_patience, onTimeout: () {});
          if (!mounted) break;
          await _renderer.setSrcObject();
        }
        await Future<void>.delayed(_pause);
      }
    } catch (e) {
      appLog.error('Own stream', e);
    } finally {
      await _renderer.dispose();
    }
  }

  @override
  void dispose() {
    _renderer.removeListener(_resized);
    _came();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => switch (_renderer.textureId) {
    final id? when !_size.isEmpty => Center(
      child: AspectRatio(
        aspectRatio: _size.aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Texture(textureId: id, filterQuality: FilterQuality.medium),
            ?widget.over,
          ],
        ),
      ),
    ),
    _ => const SizedBox.expand(),
  };
}
