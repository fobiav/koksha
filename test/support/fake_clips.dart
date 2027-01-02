// The YouTube player without a page: what it is asked is recorded.

import 'dart:async';
import 'dart:ui' show Rect;

import 'package:koksha/core/web/web_page.dart';

class FakeClipPlayer implements ClipPlayer {
  final _events = StreamController<ClipEvent>.broadcast();
  final log = <String>[];
  Rect? rect;

  /// The height of what is seen of it.
  double seen = 0;
  bool visible = false;
  bool closed = false;

  void say(ClipEventKind kind, {int at = 0, int of = 60000, int wheel = 0}) =>
      _events.add(ClipEvent(kind: kind, atMs: at, ofMs: of, wheel: wheel));

  @override
  Stream<ClipEvent> get events => _events.stream;
  @override
  void come() => log.add('come');
  @override
  void cue(String id) => log.add('cue $id');
  @override
  void play(String id) => log.add('play $id');
  @override
  void resume() => log.add('resume');
  @override
  void pause() => log.add('pause');
  @override
  void seek(Duration to) => log.add('seek ${to.inSeconds}');
  @override
  void setVolume(double volume) => log.add('volume ${volume.round()}');
  @override
  void stop() => log.add('stop');

  @override
  void place(Rect r, ({double top, double bottom}) clip, {required bool visible}) {
    if (visible) rect = r;
    seen = clip.bottom - clip.top;
    this.visible = visible;
  }

  @override
  void close() => closed = true;
}

class FakeClips implements ClipBackend {
  final player = FakeClipPlayer();
  final opened = <String>[];

  @override
  Future<ClipPlayer?> open({required String referer}) async {
    opened.add(referer);
    return player;
  }

  @override
  Future<ClipInfo?> info(String id) async => const ClipInfo(title: 'Mountains', author: 'Quiet paths');
}
