// [DirectPeer] on WebRTC.

import 'dart:async';

import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:livekit_client/livekit_client.dart' as lk;

import '../call_engine.dart';
import 'direct_streams.dart';
import 'sdp.dart';

/// Of the sound of a stream.
const _soundBitrate = 128000;

class RtcPeer implements DirectPeer {
  RtcPeer({required this.stun, required this.onCandidate, required this.onLink});

  final List<String> stun;
  final void Function(Map<String, Object?> candidate) onCandidate;
  final void Function(bool up) onLink;

  rtc.RTCPeerConnection? _pc;
  bool _agreed = false;
  final _early = <rtc.RTCIceCandidate>[];

  Future<rtc.RTCPeerConnection> _connection() async {
    if (_pc case final pc?) return pc;
    final pc = _pc = await rtc.createPeerConnection({
      'sdpSemantics': 'unified-plan',
      'iceServers': [
        for (final s in stun) {'urls': 'stun:$s'},
      ],
    });
    pc
      ..onIceCandidate = (c) {
        if (c.candidate?.isNotEmpty ?? false) onCandidate({'c': c.candidate, 'm': c.sdpMid, 'i': c.sdpMLineIndex});
      }
      ..onConnectionState = (s) {
        switch (s) {
          case rtc.RTCPeerConnectionState.RTCPeerConnectionStateConnected:
            onLink(true);
          case rtc.RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
              rtc.RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
              rtc.RTCPeerConnectionState.RTCPeerConnectionStateClosed:
            onLink(false);
          case _:
        }
      }
      ..onTrack = _onTrack;
    return pc;
  }

  @override
  Future<void> addCandidate(Map<String, Object?> candidate) async {
    final (c, m, i) = (candidate['c'], candidate['m'], candidate['i']);
    if (c is! String || m is! String? || i is! int?) return;
    final ice = rtc.RTCIceCandidate(c, m, i);
    _agreed ? await _pc?.addCandidate(ice) : _early.add(ice);
  }

  Future<void> _remote(rtc.RTCPeerConnection pc, String sdp, String type) async {
    await pc.setRemoteDescription(rtc.RTCSessionDescription(sdp, type));
    _agreed = true;
    for (final c in _early) {
      await pc.addCandidate(c);
    }
    _early.clear();
  }

  // --- the sharer ---

  rtc.RTCRtpTransceiver? _video;
  rtc.RTCRtpTransceiver? _sound;
  rtc.MediaStream? _label;
  DirectMedia? _media;
  bool _shown = true;

  @override
  Future<String> offer(DirectMedia media) async {
    final pc = await _connection();
    if (_video == null) {
      final label = _label = await rtc.createLocalMediaStream('koksha-direct');
      final svc = media.options.codec == ScreenCodec.vp9 || media.options.codec == ScreenCodec.av1;
      _video = await pc.addTransceiver(
        kind: rtc.RTCRtpMediaType.RTCRtpMediaTypeVideo,
        init: rtc.RTCRtpTransceiverInit(
          direction: rtc.TransceiverDirection.SendOnly,
          streams: [label],
          sendEncodings: [
            rtc.RTCRtpEncoding(
              active: _shown,
              maxBitrate: media.options.quality.bitrate,
              maxFramerate: media.options.quality.fps,
              scaleResolutionDownBy: media.scale,
              scalabilityMode: svc ? 'L1T3' : null,
              priority: rtc.RTCPriorityType.high,
              networkPriority: rtc.RTCPriorityType.high,
            ),
          ],
        ),
      );
      _sound = await pc.addTransceiver(
        kind: rtc.RTCRtpMediaType.RTCRtpMediaTypeAudio,
        init: rtc.RTCRtpTransceiverInit(
          direction: rtc.TransceiverDirection.SendOnly,
          streams: [label],
          sendEncodings: [rtc.RTCRtpEncoding(maxBitrate: _soundBitrate, priority: rtc.RTCPriorityType.high)],
        ),
      );
    }
    await _apply(media);
    await _prefer(_video!, media.options.codec);
    final offer = await pc.createOffer({});
    await pc.setLocalDescription(offer);
    return offer.sdp!;
  }

  /// The chosen codec first, all the others after it.
  static Future<void> _prefer(rtc.RTCRtpTransceiver video, ScreenCodec codec) async {
    final all = (await rtc.getRtpSenderCapabilities('video')).codecs ?? const <rtc.RTCRtpCodecCapability>[];
    int place(rtc.RTCRtpCodecCapability c) {
      if (c.mimeType.toLowerCase() != 'video/${codec.name}') return 2;
      // The encoders and decoders of video cards know this kind of H.264.
      return codec == ScreenCodec.h264 && !(c.sdpFmtpLine?.contains('profile-level-id=42e01f') ?? false) ? 1 : 0;
    }

    await video.setCodecPreferences([for (var i = 0; i < 3; i++) ...all.where((c) => place(c) == i)]);
  }

  @override
  Future<void> accept(String answer) async {
    final pc = _pc;
    if (pc == null) return;
    final first = !_agreed;
    final kbps = (_media?.options.quality.bitrate ?? 0) ~/ 1000;
    await _remote(pc, first ? withStartSpeed(answer, kbps * 6 ~/ 10) : answer, 'answer');
    await _tune();
  }

  @override
  Future<void> change(DirectMedia media) async {
    if (_video != null) await _apply(media);
  }

  Future<void> _apply(DirectMedia media) async {
    final before = _media;
    _media = media;
    if (media.video case final track? when track.id != before?.video?.id) await _video!.sender.replaceTrack(track);
    if (media.sound case final track? when track.id != before?.sound?.id) await _sound!.sender.replaceTrack(track);
    if (_agreed) await _tune();
  }

  @override
  Future<void> show(bool on) async {
    _shown = on;
    if (_agreed) await _tune();
  }

  /// The speed, the size and whether the picture is sent at all.
  Future<void> _tune() async {
    final sender = _video?.sender;
    final media = _media;
    if (sender == null || media == null) return;
    final params = changeable(sender);
    for (final e in params.encodings ?? const <rtc.RTCRtpEncoding>[]) {
      e
        ..active = _shown && media.options.mode != ScreenMode.sound
        ..maxBitrate = media.options.quality.bitrate
        ..maxFramerate = media.options.quality.fps
        ..scaleResolutionDownBy = media.scale;
    }
    params.degradationPreference = media.options.quality == ScreenQuality.sharp
        ? rtc.RTCDegradationPreference.MAINTAIN_RESOLUTION
        : rtc.RTCDegradationPreference.BALANCED;
    await sender.setParameters(params);
  }

  /// The plugin remembers what a sender was like before the connection was agreed on, without the
  /// numbers of its streams, and sends that back with every change. WebRTC takes it for an attempt
  /// to change the numbers and refuses everything: the size, the speed, the pause of a stream that
  /// nobody watches. LiveKit changes the same object, so one cleaning helps it too.
  static rtc.RTCRtpParameters changeable(rtc.RTCRtpSender sender) {
    final params = sender.parameters;
    for (final e in params.encodings ?? const <rtc.RTCRtpEncoding>[]) {
      e.ssrc = null;
      if (e.scalabilityMode?.isEmpty ?? false) e.scalabilityMode = null;
    }
    return params;
  }

  // --- the viewer ---

  @override
  lk.RemoteVideoTrack? video;
  @override
  lk.RemoteAudioTrack? sound;

  void _onTrack(rtc.RTCTrackEvent e) {
    final stream = e.streams.firstOrNull;
    if (stream == null) return;
    if (e.track.kind == 'video') {
      video ??= lk.RemoteVideoTrack(lk.TrackSource.screenShareVideo, stream, e.track, receiver: e.receiver);
    } else {
      sound ??= lk.RemoteAudioTrack(lk.TrackSource.screenShareAudio, stream, e.track, receiver: e.receiver);
    }
  }

  @override
  Future<String> answer(String offer) async {
    final pc = await _connection();
    await _remote(pc, offer, 'offer');
    final answer = await pc.createAnswer({});
    final sdp = withStereo(answer.sdp!, _soundBitrate);
    await pc.setLocalDescription(rtc.RTCSessionDescription(sdp, 'answer'));
    return sdp;
  }

  @override
  Future<List<rtc.StatsReport>> stats() async => await _pc?.getStats() ?? const [];

  @override
  Future<void> close() async {
    final pc = _pc;
    _pc = null;
    pc
      ?..onConnectionState = null
      ..onIceCandidate = null
      ..onTrack = null;
    await pc?.close();
    await pc?.dispose();
    await video?.dispose();
    await sound?.dispose();
    await _label?.dispose();
  }
}
