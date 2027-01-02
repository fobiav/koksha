// Sound in stereo for LiveKit. The library always asks the server for one channel, so its requests
// are corrected on the way; the voice in stereo is a track of the core next to the microphone.
// Only this file touches the insides of the libraries.

// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:flutter_webrtc/src/native/media_stream_track_impl.dart' show MediaStreamTrackNative;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:livekit_client/src/core/engine.dart' show Engine;
import 'package:livekit_client/src/core/signal_client.dart' show SignalClientRequests;
import 'package:livekit_client/src/internal/events.dart' show EngineTrackAddedEvent;
import 'package:livekit_client/src/proto/livekit_models.pb.dart' show AudioTrackFeature, ParticipantTracks, TrackInfo;
import 'package:livekit_client/src/proto/livekit_rtc.pb.dart' show AddTrackRequest, UpdateSubscription;

import '../rust/bridge/api/mic.dart' as core;
import 'voice_place.dart';

/// Names of the tracks that have two channels.
const stereoVoiceName = 'voice', screenSoundName = 'screen-audio';

class _StereoEngine extends Engine {
  _StereoEngine({required super.connectOptions, required super.roomOptions});

  @override
  Future<TrackInfo> addTrack(AddTrackRequest req) {
    if (req.name == stereoVoiceName || req.name == screenSoundName) {
      // Servers of different versions look at one or the other.
      // ignore: deprecated_member_use
      req.stereo = true;
      req.audioFeatures.add(AudioTrackFeature.TF_STEREO);
    }
    return super.addTrack(req);
  }
}

/// [onTrack] is told about a track as soon as it exists; the library itself tells when it has already
/// begun to play.
lk.Room stereoRoom(lk.RoomOptions options, {void Function(rtc.MediaStreamTrack track)? onTrack}) {
  final engine = _StereoEngine(connectOptions: const lk.ConnectOptions(), roomOptions: options);
  if (onTrack != null) {
    engine.events.on<EngineTrackAddedEvent>((e) => onTrack(e.track));
  }
  return lk.Room(roomOptions: options, engine: engine);
}

/// Tells the server whether a track is needed. `unsubscribe` of the library says nothing to it about
/// a track that the library does not have, and the server would believe that it is being received.
void askForTrack(lk.RemoteTrackPublication track, {required bool needed}) =>
    track.participant.room.engine.signalClient.sendUpdateSubscription(
      UpdateSubscription(
        participantTracks: [
          ParticipantTracks(participantSid: track.participant.sid, trackSids: [track.sid]),
        ],
        trackSids: [track.sid],
        subscribe: needed,
      ),
    );

/// The own voice heard from a chosen place. While it plays, the usual microphone track is silent;
/// it can play only while the microphone is on.
class StereoVoice {
  StereoVoice._(this._id, this._track);

  final String _id;
  final lk.LocalAudioTrack _track;
  bool _open = true;

  /// `null`: impossible here.
  static Future<StereoVoice?> create() async {
    final id = core.micStereoOpen();
    if (id == null) return null;
    try {
      final stream = await rtc.createLocalMediaStream('koksha-$id');
      final track = MediaStreamTrackNative(id, 'voice', 'audio', true, stream.ownerTag);
      await stream.addTrack(track, addToNative: false);
      return StereoVoice._(
        id,
        // Not a microphone: the library must not turn it on and off or restart it.
        lk.LocalAudioTrack(lk.TrackSource.unknown, stream, track, const lk.AudioCaptureOptions()),
      );
    } catch (_) {
      core.micStereoClose(id: id);
      rethrow;
    }
  }

  static void place(VoicePlace place) => core.micPlace(pan: place.pan, distance: place.distance);

  Future<void> publish(lk.LocalParticipant me) => me.publishAudioTrack(
    _track,
    publishOptions: const lk.AudioPublishOptions(
      name: stereoVoiceName,
      // The echo of the room must not be cut off after the voice.
      dtx: false,
      red: false,
      encoding: lk.AudioEncoding.presetMusicStereo,
    ),
  );

  // ignore: avoid_positional_boolean_parameters
  void play(bool on) {
    if (_open) core.micStereoPlay(id: _id, playing: on);
  }

  /// The voice goes the usual way again; [me] is `null` when the call is over.
  Future<void> close(lk.LocalParticipant? me) async {
    if (!_open) return;
    play(false);
    _open = false;
    try {
      final sid = _track.sid;
      if (me != null && sid != null) await me.removePublishedTrack(sid);
      await _track.stop();
    } finally {
      core.micStereoClose(id: _id);
    }
  }
}
