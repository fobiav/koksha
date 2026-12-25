// The sound of the computer for a shared screen (Windows, `rust/src/sound`): two channels, never with
// the voices of the call.

import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
// The track is made by the core, the plugin finds it by the id.
// ignore: implementation_imports
import 'package:flutter_webrtc/src/native/media_stream_track_impl.dart' show MediaStreamTrackNative;
import 'package:livekit_client/livekit_client.dart' as lk;

import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/video.dart' as bridge;
import 'call_engine.dart';

class StreamSound extends MediaStreamTrackNative {
  StreamSound._(String id, String owner) : super(id, 'sound', 'audio', true, owner);

  /// `null`: there is no sound to take.
  static Future<lk.LocalAudioTrack?> create(ScreenSource source) async {
    if (!isWindows) return null;
    final String id;
    try {
      id = bridge.screenSoundOpen(window: source.window ? source.id : null);
    } catch (e) {
      appLog.error('Stream sound', e);
      return null;
    }
    try {
      final stream = await rtc.createLocalMediaStream('koksha-$id');
      final track = StreamSound._(id, stream.ownerTag);
      await stream.addTrack(track, addToNative: false);
      // ignore: invalid_use_of_internal_member
      return lk.LocalAudioTrack(lk.TrackSource.screenShareAudio, stream, track, const lk.AudioCaptureOptions());
    } catch (_) {
      bridge.screenSoundClose(id: id);
      rethrow;
    }
  }

  @override
  Future<void> stop() {
    bridge.screenSoundClose(id: id);
    return super.stop();
  }
}
