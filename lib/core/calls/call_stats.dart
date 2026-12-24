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
    this.limitedBy = '',
    this.freezes = 0,
  });

  final int width;
  final int height;
  final int fps;
  final String codec;

  /// Why the own picture is worse than chosen: `cpu`, `bandwidth` or nothing.
  final String limitedBy;

  /// How many times the picture of someone's stream has frozen.
  final int freezes;

  @override
  String toString() => [
    '${width}x$height',
    '$fps fps',
    codec,
    if (limitedBy.isNotEmpty) 'limited by $limitedBy',
    if (freezes > 0) 'freezes: $freezes',
  ].join(', ');
}

class CallStats {
  const CallStats({
    this.ping,
    this.loss,
    this.jitter,
    this.codec,
    this.sendKbps,
    this.receiveKbps,
    this.videoOut,
    this.videoIn,
    this.quality = LinkQuality.unknown,
    this.bytesSent = 0,
    this.bytesReceived = 0,
  });

  /// Ms.
  final int? ping;

  /// The worse of the two directions, %.
  final double? loss;
  final int? jitter;

  /// Sound codec.
  final String? codec;

  /// Known from the second measurement.
  final int? sendKbps;
  final int? receiveKbps;
  final VideoStats? videoOut;
  final VideoStats? videoIn;
  final LinkQuality quality;

  final int bytesSent;
  final int bytesReceived;

  /// Add the speed: the previous measurement was [seconds] ago.
  CallStats since(CallStats prev, double seconds) => CallStats(
    ping: ping,
    loss: loss,
    jitter: jitter,
    codec: codec,
    sendKbps: _kbps(bytesSent - prev.bytesSent, seconds),
    receiveKbps: _kbps(bytesReceived - prev.bytesReceived, seconds),
    videoOut: videoOut,
    videoIn: videoIn,
    quality: quality,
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
  double? pingOut, pingIn, lossOut, jitter;
  var sent = 0.0, received = 0.0, lost = 0.0, got = 0.0;
  String? codec;
  VideoStats? videoOut, videoIn;
  VideoStats? video(StatEntry e, Map<String, StatEntry> all) {
    final w = e.number('frameWidth'), h = e.number('frameHeight');
    if (w == null || h == null || w == 0) return null;
    return VideoStats(
      width: w.round(),
      height: h.round(),
      fps: (e.number('framesPerSecond') ?? 0).round(),
      codec: all[e.text('codecId')]?.text('mimeType')?.split('/').last ?? '',
      limitedBy: switch (e.text('qualityLimitationReason')) {
        null || 'none' => '',
        final reason => reason,
      },
      freezes: (e.number('freezeCount') ?? 0).round(),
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
    loss: loss.isEmpty ? null : loss.reduce((a, b) => a > b ? a : b),
    jitter: jitter?.round(),
    codec: codec,
    videoOut: videoOut,
    videoIn: videoIn,
    quality: quality,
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
