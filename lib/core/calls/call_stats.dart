// Call connection statistics: ping, losses, speed, codec, video. WebRTC gives
// the numbers, here they are reduced to one set.

/// A participant's connection to the call server (measured by LiveKit).
enum LinkQuality { unknown, lost, poor, good, excellent }

/// Outgoing or incoming video.
class VideoStats {
  const VideoStats({
    required this.width,
    required this.height,
    required this.fps,
    this.codec = '',
    this.screen = false,
    this.limitedBy = '',
    this.freezes = 0,
    this.work = const {},
    this.counts = const {},
  });

  final int width;
  final int height;
  final int fps;
  final String codec;

  /// Encoded as a screen, not as a camera.
  final bool screen;

  /// Why the own picture is worse than chosen: `cpu`, `bandwidth` or nothing.
  final String limitedBy;

  /// How many times the picture of someone's stream has frozen.
  final int freezes;

  /// What takes time at this computer, by name: for the own stream encoding and waiting to be sent,
  /// for someone's stream waiting for the rest of the frame and decoding. The time (s) is a total of
  /// so many frames or packets.
  final Map<String, ({double time, double count})> work;

  /// Events by name, totals: packets that got lost, frames that had to be sent or asked for anew.
  final Map<String, double> counts;

  /// The same since [prev].
  VideoStats since(VideoStats? prev) => VideoStats(
    width: width,
    height: height,
    fps: fps,
    codec: codec,
    screen: screen,
    limitedBy: limitedBy,
    freezes: freezes,
    work: {
      for (final MapEntry(:key, value: now) in work.entries)
        key: switch (prev?.work[key]) {
          // Another stream started counting anew.
          final was? when was.count <= now.count => (time: now.time - was.time, count: now.count - was.count),
          _ => now,
        },
    },
    counts: _since(counts, prev?.counts),
  );

  @override
  String toString() => [
    '${width}x$height',
    '$fps fps',
    codec,
    if (screen) 'screen content',
    if (limitedBy.isNotEmpty) 'limited by $limitedBy',
    if (freezes > 0) 'freezes: $freezes',
    for (final MapEntry(:key, value: w) in work.entries)
      if (w.count > 0) '$key ${(w.time * 1000 / w.count).toStringAsFixed(1)} ms',
    for (final MapEntry(:key, :value) in counts.entries)
      if (value > 0) '$key ${value.round()}',
  ].join(', ');
}

/// What has been added to the totals since [prev]; a total that became smaller was started anew.
Map<String, double> _since(Map<String, double> now, Map<String, double>? prev) => {
  for (final MapEntry(:key, :value) in now.entries)
    key: switch (prev?[key]) {
      final was? when was <= value => value - was,
      _ => value,
    },
};

class CallStats {
  const CallStats({
    this.ping,
    this.serverPing,
    this.loss,
    this.jitter,
    this.codec,
    this.path,
    this.sendKbps,
    this.receiveKbps,
    this.videoOut,
    this.videoIn,
    this.quality = LinkQuality.unknown,
    this.sound = const {},
    this.room,
    this.bytesSent = 0,
    this.bytesReceived = 0,
  });

  /// Ms.
  final int? ping;

  /// To the call server, where what I send goes; [ping] may be of a direct connection.
  final int? serverPing;

  /// The worse of the two directions, %.
  final double? loss;
  final int? jitter;

  /// Sound codec.
  final String? codec;

  /// How the sound and the picture go: `udp`, `tcp` or `relay`.
  final String? path;

  /// Known from the second measurement.
  final int? sendKbps;
  final int? receiveKbps;
  final VideoStats? videoOut;
  final VideoStats? videoIn;
  final LinkQuality quality;

  /// The sound that comes, in totals: packets lost, and the ms that had to be made up, squeezed or
  /// stretched. This is what crackles.
  final Map<String, double> sound;

  /// How much the network lets me send, kbit/s.
  final int? room;

  final int bytesSent;
  final int bytesReceived;

  /// Add the speed: the previous measurement was [seconds] ago.
  CallStats since(CallStats prev, double seconds) => CallStats(
    ping: ping,
    serverPing: serverPing,
    loss: loss,
    jitter: jitter,
    codec: codec,
    path: path,
    sendKbps: _kbps(bytesSent - prev.bytesSent, seconds),
    receiveKbps: _kbps(bytesReceived - prev.bytesReceived, seconds),
    videoOut: videoOut?.since(prev.videoOut),
    videoIn: videoIn?.since(prev.videoIn),
    quality: quality,
    sound: _since(sound, prev.sound),
    room: room,
    bytesSent: bytesSent,
    bytesReceived: bytesReceived,
  );

  static int _kbps(int bytes, double seconds) => bytes <= 0 || seconds <= 0 ? 0 : (bytes * 8 / 1000 / seconds).round();
}

/// A WebRTC report entry.
class StatEntry {
  const StatEntry(this.id, this.type, this.values);

  final String id;
  final String type;
  final Map<dynamic, dynamic> values;

  /// A number: some platforms give it as a number, others as a string.
  double? number(String key) => switch (values[key]) {
    final num v => v.toDouble(),
    final String v => double.tryParse(v),
    _ => null,
  };

  String? text(String key) => values[key]?.toString();
}

/// Reduce track reports ([local] are mine) to one set.
CallStats readCallStats(List<({bool local, List<StatEntry> entries})> reports, LinkQuality quality) {
  double? pingServer, pingOut, pingIn, lossOut, jitter;
  var sent = 0.0, received = 0.0, lost = 0.0, got = 0.0;
  final sound = <String, double>{};
  double? room;
  String? codec, path;
  VideoStats? videoOut, videoIn;
  VideoStats? video(StatEntry e, Map<String, StatEntry> all) {
    final w = e.number('frameWidth'), h = e.number('frameHeight');
    if (w == null || h == null || w == 0) return null;
    return VideoStats(
      width: w.round(),
      height: h.round(),
      fps: (e.number('framesPerSecond') ?? 0).round(),
      codec: all[e.text('codecId')]?.text('mimeType')?.split('/').last ?? '',
      screen: e.text('contentType') == 'screenshare',
      limitedBy: switch (e.text('qualityLimitationReason')) {
        null || 'none' => '',
        final reason => reason,
      },
      freezes: (e.number('freezeCount') ?? 0).round(),
      work: {
        for (final (name, time, count) in const [
          ('encoding', 'totalEncodeTime', 'framesEncoded'),
          ('queue', 'totalPacketSendDelay', 'packetsSent'),
          ('buffer', 'jitterBufferDelay', 'jitterBufferEmittedCount'),
          ('decoding', 'totalDecodeTime', 'framesDecoded'),
        ])
          if (e.number(time) case final t?) name: (time: t, count: e.number(count) ?? 0),
      },
      counts: {
        for (final (name, key) in const [
          ('lost packets', 'packetsLost'),
          ('sent again', 'retransmittedPacketsSent'),
          ('asked again', 'nackCount'),
          ('new pictures asked', 'pliCount'),
          ('key frames', 'keyFramesEncoded'),
          ('dropped frames', 'framesDropped'),
        ])
          name: ?e.number(key),
      },
    );
  }

  for (final (:local, :entries) in reports) {
    final all = {for (final e in entries) e.id: e};
    for (final e in entries) {
      final audio = (e.text('kind') ?? e.text('mediaType')) == 'audio';
      switch (e.type) {
        case 'candidate-pair':
          final rtt = e.number('currentRoundTripTime');
          if (rtt == null || e.text('state') != 'succeeded' || e.text('nominated') == 'false') continue;
          local ? pingOut = rtt * 1000 : pingIn = rtt * 1000;
          // Direct connections come after the server.
          if (local) pingServer ??= rtt * 1000;
          if (local) room = e.number('availableOutgoingBitrate') ?? room;
          final mine = all[e.text('localCandidateId')];
          path ??= mine?.text('candidateType') == 'relay' ? 'relay' : mine?.text('protocol');
        case 'outbound-rtp':
          sent += e.number('bytesSent') ?? 0;
          if (!audio) videoOut = video(e, all) ?? videoOut;
        case 'inbound-rtp':
          received += e.number('bytesReceived') ?? 0;
          if (audio) {
            final n = e.number('packetsLost') ?? 0;
            lost += n < 0 ? 0 : n;
            got += e.number('packetsReceived') ?? 0;
            final j = (e.number('jitter') ?? 0) * 1000;
            if (jitter == null || j > jitter) jitter = j;
            // The silence of a person who does not speak is concealed too, and nobody hears that.
            final concealed = e.number('concealedSamples');
            for (final (name, value, per) in [
              ('lost', e.number('packetsLost'), 1),
              ('made up ms', concealed == null ? null : concealed - (e.number('silentConcealedSamples') ?? 0), 48),
              ('squeezed ms', e.number('removedSamplesForAcceleration'), 48),
              ('stretched ms', e.number('insertedSamplesForDeceleration'), 48),
            ]) {
              if (value != null) sound[name] = (sound[name] ?? 0) + value / per;
            }
          } else {
            videoIn = video(e, all) ?? videoIn;
          }
        case 'remote-inbound-rtp' when audio:
          final f = e.number('fractionLost');
          if (f != null) lossOut = f * 100;
        case 'codec':
          final mime = e.text('mimeType') ?? '';
          if (mime.startsWith('audio/')) codec ??= mime.split('/').last;
      }
    }
  }
  final lossIn = lost + got > 0 ? lost / (lost + got) * 100 : null;
  final loss = [?lossIn, ?lossOut];
  return CallStats(
    ping: (pingOut ?? pingIn)?.round(),
    serverPing: pingServer?.round(),
    loss: loss.isEmpty ? null : loss.reduce((a, b) => a > b ? a : b),
    jitter: jitter?.round(),
    codec: codec,
    path: path,
    videoOut: videoOut,
    videoIn: videoIn,
    quality: quality,
    sound: sound,
    room: room == null ? null : (room / 1000).round(),
    bytesSent: sent.round(),
    bytesReceived: received.round(),
  );
}

/// Microphone volume from the report of its track: 0…1.
double? readAudioLevel(List<StatEntry> entries, {required bool local}) {
  final type = local ? 'media-source' : 'inbound-rtp';
  for (final e in entries) {
    if (e.type == type) {
      if (e.number('audioLevel') case final v?) return v;
    }
  }
  return null;
}
