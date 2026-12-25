// Small changes of session descriptions that WebRTC has no other way for.

/// Adds [extra] to the parameters of a codec: [payload] in [lines].
void _parameters(List<String> lines, String payload, String extra) {
  final at = lines.indexWhere((l) => l.startsWith('a=fmtp:$payload '));
  if (at >= 0) {
    lines[at] = '${lines[at]};$extra';
  } else {
    final codec = lines.indexWhere((l) => l.startsWith('a=rtpmap:$payload '));
    if (codec >= 0) lines.insert(codec + 1, 'a=fmtp:$payload $extra');
  }
}

String _change(String sdp, void Function(List<String> lines) change) {
  final lines = sdp.split('\r\n');
  change(lines);
  return lines.join('\r\n');
}

/// The sound of a stream has two channels; without this in the answer WebRTC makes one of them.
String withStereo(String sdp, int bitrate) => _change(sdp, (lines) {
  for (final l in [...lines]) {
    final opus = RegExp(r'^a=rtpmap:(\d+) opus/').firstMatch(l)?.group(1);
    if (opus != null) _parameters(lines, opus, 'stereo=1;sprop-stereo=1;maxaveragebitrate=$bitrate');
  }
});

/// A stream begins with this speed (kbit/s) at once: otherwise its first seconds are a blur.
String withStartSpeed(String sdp, int kbps) => _change(sdp, (lines) {
  final video = lines.where((l) => l.startsWith('m=video ')).firstOrNull?.split(' ');
  if (video != null && video.length > 3) _parameters(lines, video[3], 'x-google-start-bitrate=$kbps');
});
