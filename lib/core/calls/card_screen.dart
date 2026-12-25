// A whole screen captured by the video card (Windows, `rust/src/screen`): only the picture that is
// already small comes to the encoder.

import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
// The track is made by the core, the plugin finds it by the id.
// ignore: implementation_imports
import 'package:flutter_webrtc/src/native/media_stream_track_impl.dart' show MediaStreamTrackNative;
import 'package:livekit_client/livekit_client.dart' as lk;

import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/video.dart' as bridge;
import 'call_engine.dart';

class CardScreen extends MediaStreamTrackNative {
  CardScreen._(String id, String owner) : super(id, 'screen', 'video', true, owner);

  /// `null`: the usual capture has to be used.
  static Future<lk.LocalVideoTrack?> create(ScreenSource source, lk.ScreenShareCaptureOptions options) async {
    final screen = int.tryParse(source.id);
    if (!isWindows || source.window || screen == null) return null;
    final size = options.params.dimensions;
    String? id;
    try {
      id = bridge.screenCaptureOpen(
        screen: screen,
        width: size.width,
        height: size.height,
        fps: options.maxFrameRate?.round() ?? 30,
        cursor: true,
      );
      await bridge.screenCaptureReady(id: id);
    } catch (e) {
      if (id != null) bridge.screenCaptureClose(id: id);
      appLog.add('Stream', 'the screen is captured in the usual way: $e');
      return null;
    }
    try {
      final stream = await rtc.createLocalMediaStream('koksha-$id');
      final track = CardScreen._(id, stream.ownerTag);
      await stream.addTrack(track, addToNative: false);
      // ignore: invalid_use_of_internal_member
      return lk.LocalVideoTrack(lk.TrackSource.screenShareVideo, stream, track, options);
    } catch (_) {
      bridge.screenCaptureClose(id: id);
      rethrow;
    }
  }

  // ignore: avoid_positional_boolean_parameters
  void showCursor(bool on) => bridge.screenCaptureCursor(id: id, shown: on);

  /// A picture for the one who shares, `null` if there is nothing new.
  bridge.ScreenPreview? preview(int width) => bridge.screenCapturePreview(id: id, width: width);

  @override
  Future<void> stop() {
    bridge.screenCaptureClose(id: id);
    return super.stop();
  }
}
