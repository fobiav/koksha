// [DirectPeer] on WebRTC.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:livekit_client/livekit_client.dart' as lk;

import '../call_engine.dart';
import 'direct_streams.dart';
import 'sdp.dart';

/// Of the sound of a stream.
const _streamBitrate = 128000;

/// Of a voice: as much as it needs to be clear, also in stereo.
const _voiceBitrate = 64000;

class RtcPeer implements DirectPeer {
  RtcPeer({
    required this.stun,
    required this.onCandidate,
    required this.onLink,
    required this.onData,
    this.voice = false,
  });

  /// Carries the voice of a person and nothing else.
  final bool voice;

  final List<String> stun;
  final void Function(Map<String, Object?> candidate) onCandidate;
  final void Function(bool up) onLink;
  final void Function(String topic, Uint8List data) onData;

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
      ..onTrack = _onTrack
      ..onDataChannel = _carry;
    return pc;
  }

  // --- messages ---

  /// Made by the sharer. In one everything comes in its order, from the other a late message is
  /// never waited for.
  static const _sure = 'sure', _fast = 'fast';
  final _channels = <String, rtc.RTCDataChannel>{};

  /// The other side listens to the channels: older versions do not.
  bool _heard = false;

  Future<void> _openChannels(rtc.RTCPeerConnection pc) async {
    _carry(await pc.createDataChannel(_sure, rtc.RTCDataChannelInit()..binaryType = 'binary'));
    _carry(
      await pc.createDataChannel(
        _fast,
        rtc.RTCDataChannelInit()
          ..binaryType = 'binary'
          ..ordered = false
          ..maxRetransmits = 0,
      ),
    );
  }

  void _carry(rtc.RTCDataChannel channel) {
    final label = channel.label;
    if (label != _sure && label != _fast) return;
    _channels[label!] = channel;
    void greet() {
      if (label == _sure) unawaited(channel.send(_packed('', Uint8List(0))).catchError((Object _) {}));
    }

    channel
      ..onDataChannelState = (s) {
        if (s == rtc.RTCDataChannelState.RTCDataChannelOpen) greet();
      }
      ..onMessage = (m) {
        _heard = true;
        if (!m.isBinary || m.binary.isEmpty) return;
        final data = m.binary, length = data.first;
        if (length == 0 || data.length <= length) return;
        onData(utf8.decode(data.sublist(1, 1 + length), allowMalformed: true), data.sublist(1 + length));
      };
    if (channel.state == rtc.RTCDataChannelState.RTCDataChannelOpen) greet();
  }

  /// The length of the topic, the topic, the message.
  static rtc.RTCDataChannelMessage _packed(String topic, Uint8List data) {
    final name = utf8.encode(topic);
    return rtc.RTCDataChannelMessage.fromBinary(
      (BytesBuilder(copy: false)
            ..addByte(name.length)
            ..add(name)
            ..add(data))
          .takeBytes(),
    );
  }

  @override
  bool send(String topic, Uint8List data, {required bool fast}) {
    final channel = _channels[fast ? _fast : _sure];
    if (!_heard || channel == null || channel.state != rtc.RTCDataChannelState.RTCDataChannelOpen) return false;
    unawaited(channel.send(_packed(topic, data)).catchError((Object _) {}));
    return true;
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

  int get _bitrate => voice ? _voiceBitrate : _streamBitrate;

  rtc.RTCRtpTransceiver? _video;
  rtc.RTCRtpTransceiver? _sound;
  rtc.MediaStream? _label;
  DirectMedia? _media;
  bool _shown = true;

  @override
  Future<String> offer(DirectMedia media) async {
    final pc = await _connection();
    if (_sound == null) {
      if (!voice) await _openChannels(pc);
      final label = _label = await rtc.createLocalMediaStream('koksha-direct');
      if (!voice) {
        _video = await pc.addTransceiver(
          kind: rtc.RTCRtpMediaType.RTCRtpMediaTypeVideo,
          init: rtc.RTCRtpTransceiverInit(
            direction: rtc.TransceiverDirection.SendOnly,
            streams: [label],
            sendEncodings: [
              rtc.RTCRtpEncoding(
                active: _shown,
                maxBitrate: media.bitrate,
                maxFramerate: media.fps,
                scaleResolutionDownBy: media.scale,
                scalabilityMode: media.options.codec == ScreenCodec.vp9 ? 'L1T3' : null,
                priority: rtc.RTCPriorityType.high,
                networkPriority: rtc.RTCPriorityType.high,
              ),
            ],
          ),
        );
      }
      _sound = await pc.addTransceiver(
        kind: rtc.RTCRtpMediaType.RTCRtpMediaTypeAudio,
        init: rtc.RTCRtpTransceiverInit(
          direction: rtc.TransceiverDirection.SendOnly,
          streams: [label],
          sendEncodings: [rtc.RTCRtpEncoding(maxBitrate: _bitrate, priority: rtc.RTCPriorityType.high)],
        ),
      );
    }
    await _apply(media);
    if (_video case final video?) await _prefer(video, media.options.codec);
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
    final kbps = (_media?.bitrate ?? 0) ~/ 1000;
    await _remote(pc, first ? withStartSpeed(answer, kbps * 6 ~/ 10) : answer, 'answer');
    await _tune();
  }

  @override
  Future<void> change(DirectMedia media) async {
    if (_sound != null) await _apply(media);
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
        ..maxBitrate = media.bitrate
        ..maxFramerate = media.fps
        ..scaleResolutionDownBy = media.scale;
    }
    params.degradationPreference = media.gives;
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
      sound ??= lk.RemoteAudioTrack(
        voice ? lk.TrackSource.microphone : lk.TrackSource.screenShareAudio,
        stream,
        e.track,
        receiver: e.receiver,
      );
    }
  }

  @override
  Future<String> answer(String offer) async {
    final pc = await _connection();
    await _remote(pc, offer, 'offer');
    final answer = await pc.createAnswer({});
    final sdp = withStereo(answer.sdp!, _bitrate);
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
      ..onTrack = null
      ..onDataChannel = null;
    for (final channel in _channels.values) {
      channel
        ..onMessage = null
        ..onDataChannelState = null;
    }
    _channels.clear();
    await pc?.close();
    await pc?.dispose();
    await video?.dispose();
    await sound?.dispose();
    await _label?.dispose();
  }
}
