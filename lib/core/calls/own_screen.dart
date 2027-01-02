import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';

import '../log.dart';
import '../windows/native_windows.dart';
import 'card_screen.dart';

/// The own shared screen, only to see what the others see. Each frame is copied, sent to the video
/// card and the whole window is drawn anew, all of that on the computer that is busy with the stream
/// already. So only some frames a second are shown, and the core makes them as small as their place
/// is; the plugin copies whole ones, and there are fewer of them.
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
  static const _cardPause = Duration(milliseconds: 50);
  static const _patience = Duration(seconds: 1);

  final _renderer = rtc.RTCVideoRenderer();

  /// A frame has come.
  Completer<void>? _frame;
  Size _size = Size.zero;

  /// What the core has given: the plugin cannot show its tracks.
  ui.Image? _picture;

  /// How wide the picture has to be for its place.
  int _width() {
    final width = (context.findRenderObject()! as RenderBox).size.width * MediaQuery.devicePixelRatioOf(context);
    return width.ceil().clamp(320, 1280);
  }

  @override
  void initState() {
    super.initState();
    if (widget.track.mediaStreamTrack case final CardScreen card) return unawaited(_showCard(card));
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

  Future<void> _showCard(CardScreen card) async {
    // The size of the place is known after the first layout.
    await WidgetsBinding.instance.endOfFrame;
    while (true) {
      if (!mounted) return;
      if (windowSeenAt(context)) {
        if (card.preview(_width()) case final p?) {
          final done = Completer<ui.Image>();
          ui.decodeImageFromPixels(p.rgba, p.width, p.height, ui.PixelFormat.rgba8888, done.complete);
          final picture = await done.future;
          if (!mounted) return picture.dispose();
          final old = _picture;
          setState(() => _picture = picture);
          old?.dispose();
        }
      }
      await Future<void>.delayed(_cardPause);
    }
  }

  @override
  void dispose() {
    _picture?.dispose();
    _renderer.removeListener(_resized);
    _came();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => switch ((_picture, _renderer.textureId)) {
    (final picture?, _) => _shown(
      picture.width / picture.height,
      RawImage(image: picture, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
    ),
    (_, final id?) when !_size.isEmpty => _shown(
      _size.aspectRatio,
      Texture(textureId: id, filterQuality: FilterQuality.medium),
    ),
    _ => const SizedBox.expand(),
  };

  Widget _shown(double ratio, Widget picture) => Center(
    child: AspectRatio(
      aspectRatio: ratio,
      child: Stack(fit: StackFit.expand, children: [picture, ?widget.over]),
    ),
  );
}
