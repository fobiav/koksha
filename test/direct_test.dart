import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:koksha/core/calls/call_engine.dart';
import 'package:koksha/core/calls/direct/direct_choice.dart';
import 'package:koksha/core/calls/direct/direct_streams.dart';
import 'package:koksha/core/calls/direct/sdp.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:livekit_client/livekit_client.dart' as lk;

class _Track extends Fake implements rtc.MediaStreamTrack {
  _Track(this.id);

  @override
  final String id;
}

class FakePeer implements DirectPeer {
  FakePeer(this.onLink, this.onData);

  final void Function(bool up) onLink;
  final void Function(String topic, Uint8List data) onData;

  /// Whether the other side listens.
  bool listens = true;

  @override
  bool send(String topic, Uint8List data, {required bool fast}) {
    if (listens) log.add('$topic ${data.length} ${fast ? 'fast' : 'sure'}');
    return listens;
  }

  final log = <String>[];
  Object? broken;
  bool closed = false;

  @override
  Future<String> offer(DirectMedia media) async {
    if (broken case final e?) throw e;
    log.add('offer ${media.options.codec.name}');
    return 'offer';
  }

  @override
  Future<void> accept(String answer) async => log.add('accept $answer');

  @override
  Future<void> change(DirectMedia media) async => log.add('change ${media.options.quality.name}');

  @override
  Future<void> show(bool on) async => log.add('show $on');

  @override
  Future<String> answer(String offer) async => 'answer';

  @override
  Future<void> addCandidate(Map<String, Object?> candidate) async => log.add('ice ${candidate['c']}');

  @override
  lk.RemoteVideoTrack? get video => null;

  @override
  lk.RemoteAudioTrack? get sound => null;

  @override
  Future<List<rtc.StatsReport>> stats() async => const [];

  @override
  Future<void> close() async => closed = true;
}

/// Participants whose messages reach each other.
class Net {
  final people = <String, DirectStreams>{};
  final peers = <String, List<FakePeer>>{};

  /// Messages, for the checks.
  final said = <String>[];

  DirectStreams add(String name) {
    final streams = people[name] = DirectStreams(
      open: ({required stun, required onCandidate, required onLink, required onData}) {
        final peer = FakePeer(onLink, onData);
        peers.putIfAbsent(name, () => []).add(peer);
        return peer;
      },
      send: (m, {to}) {
        said.add('$name ${m['t']}${to == null ? '' : ' $to'}');
        for (final MapEntry(:key, :value) in people.entries) {
          if (key != name && (to == null || to == key)) scheduleMicrotask(() => value.receive(name, m));
        }
      },
      changed: () {},
      onData: (from, topic, data) => heard.add('$name: $topic ${data.length} from $from'),
    );
    for (final MapEntry(:key, :value) in people.entries) {
      value.people({...people.keys}..remove(key));
    }
    return streams;
  }

  /// Messages of the call that came directly.
  final heard = <String>[];

  FakePeer peer(String name) => peers[name]!.last;

  void link(String a, String b, {required bool up}) {
    peer(a).onLink(up);
    peer(b).onLink(up);
  }

  void close() {
    for (final p in people.values) {
      p.close();
    }
  }
}

const _direct = DirectMedia(options: ScreenShareOptions(codec: ScreenCodec.h264, direct: true));

void main() {
  test('messages of the call take the direct way while there is one', () async {
    final net = Net();
    final a = net.add('a'), b = net.add('b');
    final data = Uint8List(3);
    b.watch('a', true);
    a.share(_direct);
    await pumpEventQueue();
    expect(b.sendData('a', 'ctl', data, fast: true), isFalse, reason: 'not connected yet');
    net.link('a', 'b', up: true);
    expect(b.sendData('a', 'ctl', data, fast: true), isTrue);
    expect(a.sendData('b', 'ctl', data, fast: false), isTrue);
    expect(net.peer('b').log.last, 'ctl 3 fast');
    expect(net.peer('a').log.last, 'ctl 3 sure');
    expect(a.sendData('c', 'ctl', data, fast: false), isFalse, reason: 'nobody there');
    net.peer('a').onData('ctl', data);
    expect(net.heard, ['a: ctl 3 from b']);
    // An older version does not listen.
    net.peer('b').listens = false;
    expect(b.sendData('a', 'ctl', data, fast: true), isFalse);
    net.link('a', 'b', up: false);
    expect(a.sendData('b', 'ctl', data, fast: false), isFalse);
    net.close();
  });

  test('two voices go both ways, each over a connection of its own', () async {
    final net = Net();
    final a = net.add('a'), b = net.add('b');
    for (final (one, other) in [(a, 'b'), (b, 'a')]) {
      one
        ..watch(other, true)
        ..share(DirectMedia.voice(_Track('mic')));
    }
    await pumpEventQueue();
    expect([net.peers['a']?.length, net.peers['b']?.length], [2, 2]);
    for (final peer in [...net.peers['a']!, ...net.peers['b']!]) {
      peer.onLink(true);
    }
    expect([a.up('b'), b.up('a')], [true, true]);
    // The microphone was turned on again: it has another track.
    a.share(DirectMedia.voice(_Track('mic 2')));
    await pumpEventQueue();
    expect(net.peers['a']!.expand((p) => p.log).where((l) => l.startsWith('change')), hasLength(1));
    // Without a microphone the voice has nowhere to come from, the other one goes on.
    a.share(null);
    await pumpEventQueue();
    expect([a.up('b'), b.up('a')], [true, false]);
    net.close();
  });

  test('voices go directly only in direct chats, and not yet', () {
    RoomItem room(RoomKind kind) => RoomItem(
      roomId: '!r',
      kind: kind,
      title: '',
      archived: false,
      markedUnread: false,
      mentioned: false,
      mentionsQuiet: false,
      groupMentionsQuiet: false,
      muted: false,
      peerDeleted: false,
      pinned: false,
      unused: false,
      memberCount: 2,
      unread: 0,
      myRole: Role.member,
      canInvite: false,
      canCreateChannels: false,
      proposals: 0,
    );
    expect(directVoicesOf(room(RoomKind.dm)), isFalse);
    expect(directVoicesOf(room(RoomKind.dm), enabled: true), isTrue);
    expect(directVoicesOf(room(RoomKind.group), enabled: true), isFalse);
    expect(directVoicesOf(null, enabled: true), isFalse);
  });

  test('a stream goes directly and follows the changes of the sharer', () async {
    final net = Net();
    final a = net.add('a'), b = net.add('b');
    b.watch('a', true);
    a.share(_direct);
    await pumpEventQueue();
    expect(b.offers('a'), isTrue);
    expect(net.peer('a').log, ['offer h264', 'accept answer']);
    // The server is not asked while the connection is being made.
    expect(b.holds('a'), isTrue);
    expect(b.stream('a'), isNull);
    net.link('a', 'b', up: true);
    expect(a.viewers, {'b'});
    expect((b.up('a'), b.stream('a')), (true, net.peer('b')));

    b.show('a', false);
    a.share(
      const DirectMedia(
        options: ScreenShareOptions(codec: ScreenCodec.h264, quality: ScreenQuality.sharp, direct: true),
      ),
    );
    // Another codec has to be agreed on again.
    a.share(const DirectMedia(options: ScreenShareOptions(codec: ScreenCodec.vp9, direct: true)));
    await pumpEventQueue();
    expect(net.peer('a').log.skip(2), unorderedEquals(['show false', 'change sharp', 'offer vp9', 'accept answer']));

    a.share(null);
    await pumpEventQueue();
    expect(a.viewers, isEmpty);
    expect((b.holds('a'), net.peer('a').closed), (false, true));
    net.close();
  });

  test('a lost connection may return', () async {
    final net = Net();
    final a = net.add('a'), b = net.add('b');
    a.share(_direct);
    await pumpEventQueue();
    b.watch('a', true);
    await pumpEventQueue();
    expect(b.holds('a'), isTrue);
    net.link('a', 'b', up: true);
    // The last picture stays until the server sends the stream.
    net.link('a', 'b', up: false);
    expect((b.up('a'), b.holds('a'), b.stream('a')), (false, false, net.peer('b')));
    net.link('a', 'b', up: true);
    expect(b.up('a'), isTrue);
    net.close();
  });

  test('a bad direct way is left until the next stream', () async {
    final net = Net();
    final a = net.add('a'), b = net.add('b');
    b.watch('a', true);
    a.share(_direct);
    await pumpEventQueue();
    net.link('a', 'b', up: true);
    expect(b.up('a'), isTrue);
    b.leave('a');
    expect((b.up('a'), b.holds('a')), (false, false), reason: 'the server is asked for the stream');
    expect(b.stream('a'), isNotNull, reason: 'its picture goes on meanwhile');
    net.peer('b').onLink(true);
    expect(b.up('a'), isFalse);
    a.share(_direct);
    await pumpEventQueue();
    expect(net.peers['b'], hasLength(1));
    a.share(null);
    await pumpEventQueue();
    a.share(_direct);
    await pumpEventQueue();
    expect(net.peers['b'], hasLength(2), reason: 'another stream');
    net.close();
  });

  test('nobody waits longer than the patience', () async {
    final net = Net();
    final a = net.add('a'), b = net.add('b');
    a.share(_direct);
    await pumpEventQueue();
    b.watch('a', true);
    await Future<void>.delayed(directPatience + const Duration(milliseconds: 200));
    expect((b.holds('a'), net.peer('b').closed, net.peer('a').closed), (false, true, true));
    // The same stream is not tried again, the next one is.
    final tries = net.peers['b']!.length;
    b
      ..watch('a', false)
      ..watch('a', true);
    a.share(const DirectMedia(options: ScreenShareOptions(codec: ScreenCodec.h264)));
    await pumpEventQueue();
    expect((b.offers('a'), net.peers['b']!.length), (false, tries));
    a.share(_direct);
    await pumpEventQueue();
    expect(net.peers['b']!.length, tries + 1);
    net.close();
  });

  test('only so many viewers are served directly, a broken one is sent to the server', () async {
    final net = Net();
    final a = net.add('a')..share(_direct);
    final all = [for (var i = 0; i < directViewers + 1; i++) net.add('v$i')];
    await pumpEventQueue();
    for (final v in all) {
      v.watch('a', true);
    }
    await pumpEventQueue();
    expect([for (final v in all) v.holds('a')], [for (var i = 0; i < directViewers; i++) true, false]);

    net.peers['a']!.first.broken = StateError('no');
    a.share(const DirectMedia(options: ScreenShareOptions(codec: ScreenCodec.vp9, direct: true)));
    await pumpEventQueue();
    expect((all[0].holds('a'), all[1].holds('a')), (false, true));

    // Whoever leaves the call frees the place.
    net.people.remove('v1')!.close();
    a.people({'v0', 'v2', 'v3', 'v4'});
    await pumpEventQueue();
    expect(net.peers['a']![1].closed, isTrue);
    net.close();
  });

  test('the answer asks for stereo, the start is fast', () {
    const sdp =
        'v=0\r\nm=audio 9 UDP/TLS/RTP/SAVPF 111\r\na=rtpmap:111 opus/48000/2\r\na=fmtp:111 minptime=10\r\n'
        'm=video 9 UDP/TLS/RTP/SAVPF 96 97\r\na=rtpmap:96 VP8/90000\r\na=rtpmap:97 rtx/90000\r\na=fmtp:97 apt=96\r\n';
    expect(
      withStereo(sdp, 128000),
      contains('a=fmtp:111 minptime=10;stereo=1;sprop-stereo=1;maxaveragebitrate=128000\r\n'),
    );
    expect(withStartSpeed(sdp, 4800), contains('a=rtpmap:96 VP8/90000\r\na=fmtp:96 x-google-start-bitrate=4800\r\n'));
  });
}
