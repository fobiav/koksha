// The YouTube player inside the app window: a system window that the core holds
// over a place in the interface. Windows only so far.

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../platform.dart';
import '../rust/bridge/api/web.dart' as bridge;

export '../rust/bridge/api/web.dart' show ClipEvent, ClipEventKind, ClipInfo;

/// An open player; it shows nothing until it is placed.
abstract interface class ClipPlayer {
  Stream<bridge.ClipEvent> get events;

  /// Into the window of the app that is used now.
  void come();

  /// Get ready to play.
  void cue(String id);
  void play(String id);
  void resume();
  void pause();
  void seek(Duration to);

  /// 0…100.
  void setVolume(double volume);
  void stop();

  /// [rect] is the place from the window corner in screen pixels; [clip] is the
  /// visible vertical part (from the top of the page).
  void place(Rect rect, ({double top, double bottom}) clip, {required bool visible});
  void close();
}

abstract interface class ClipBackend {
  /// `null`: clips cannot be shown inside the app here.
  Future<ClipPlayer?> open({required String referer});

  Future<bridge.ClipInfo?> info(String id);
}

class CoreClipBackend implements ClipBackend {
  const CoreClipBackend();

  @override
  Future<ClipPlayer?> open({required String referer}) async {
    if (!isWindows || !await bridge.webSupported()) return null;
    final dir = await getApplicationSupportDirectory();
    final page = bridge.WebPage.open(referer: referer, dataDir: '${dir.path}\\web');
    return page == null ? null : _CorePlayer(page);
  }

  @override
  Future<bridge.ClipInfo?> info(String id) => bridge.clipInfo(id: id);
}

class _CorePlayer implements ClipPlayer {
  _CorePlayer(this._page) : events = _page.events().asBroadcastStream();

  final bridge.WebPage _page;

  @override
  final Stream<bridge.ClipEvent> events;

  @override
  void come() => _page.come();
  @override
  void cue(String id) => _page.cue(id: id);
  @override
  void play(String id) => _page.play(id: id);
  @override
  void resume() => _page.resume();
  @override
  void pause() => _page.pause();
  @override
  void seek(Duration to) => _page.seek(seconds: to.inMilliseconds / 1000);
  @override
  void setVolume(double volume) => _page.volume(volume: volume);
  @override
  void stop() => _page.stop();

  @override
  void place(Rect rect, ({double top, double bottom}) clip, {required bool visible}) => _page.place(
    left: rect.left.round(),
    top: rect.top.round(),
    width: rect.width.round(),
    height: rect.height.round(),
    clipTop: clip.top.round(),
    clipBottom: clip.bottom.round(),
    visible: visible,
  );

  @override
  void close() => _page.dispose();
}

final clipBackendProvider = Provider<ClipBackend>((ref) => const CoreClipBackend());

/// A place for the picture of the player: follows its own position and moves the
/// picture along. Without this place nothing is seen of it.
class ClipPicture extends StatefulWidget {
  const ClipPicture({super.key, required this.player, required this.shown});

  final ClipPlayer player;

  /// Until then it is here but lets what is under it be seen: a hidden page would
  /// not start to play.
  final bool shown;

  @override
  State<ClipPicture> createState() => _ClipPictureState();
}

class _ClipPictureState extends State<ClipPicture> {
  late StreamSubscription<bridge.ClipEvent> _wheel;

  /// What of the picture is seen, logical pixels.
  Rect _seen = Rect.zero;

  @override
  void initState() {
    super.initState();
    _wheel = _listen();
    _follow(Duration.zero);
  }

  @override
  void didUpdateWidget(ClipPicture old) {
    super.didUpdateWidget(old);
    if (old.player == widget.player) return;
    _hide(old.player);
    _wheel.cancel();
    _wheel = _listen();
  }

  StreamSubscription<bridge.ClipEvent> _listen() =>
      widget.player.events.where((e) => e.kind == bridge.ClipEventKind.wheel).listen((e) => _scroll(e.wheel));

  /// The page takes the wheel away from the window, so it is given back: what this place lies in
  /// scrolls as under any other message.
  void _scroll(int by) {
    if (!mounted || _seen.isEmpty) return;
    GestureBinding.instance.handlePointerEvent(
      PointerScrollEvent(
        viewId: View.of(context).viewId,
        position: _seen.center,
        scrollDelta: Offset(0, by.toDouble()),
      ),
    );
  }

  @override
  void dispose() {
    _wheel.cancel();
    _hide(widget.player);
    super.dispose();
  }

  static void _hide(ClipPlayer player) => player.place(Rect.zero, (top: 0, bottom: 0), visible: false);

  // After every frame: scrolling, resizing and menus on top always come as a
  // new frame.
  void _follow(Duration _) => WidgetsBinding.instance.addPostFrameCallback((d) {
    if (!mounted) return;
    _place();
    _follow(d);
  });

  void _place() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return;
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (!current || _offstage(box)) return _hide(widget.player);
    final view = View.of(context);
    final k = view.devicePixelRatio;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    var clip = rect;
    final list = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (list is RenderBox && list.hasSize) clip = rect.intersect(list.localToGlobal(Offset.zero) & list.size);
    _seen = clip;
    // The page is a system window over the app: it would cover a menu or a panel that opens
    // over this place, so it hides while anything lies on it.
    if (_covered(clip, view.viewId)) return _hide(widget.player);
    widget.player.place(Rect.fromLTWH(rect.left * k, rect.top * k, rect.width * k, rect.height * k), (
      top: (clip.top - rect.top) * k,
      bottom: ((widget.shown ? clip.bottom : clip.top) - rect.top) * k,
    ), visible: clip.height > 1 && clip.width > 1);
  }

  final _spot = GlobalKey();

  /// Something of the app lies over a part of [clip] (global logical pixels).
  bool _covered(Rect clip, int viewId) {
    final own = _spot.currentContext?.findRenderObject();
    if (own == null || clip.width < 2 || clip.height < 2) return false;
    const steps = 4;
    for (var i = 0; i <= steps; i++) {
      for (var j = 0; j <= steps; j++) {
        final at = Offset(clip.left + 1 + (clip.width - 2) * i / steps, clip.top + 1 + (clip.height - 2) * j / steps);
        final hit = HitTestResult();
        WidgetsBinding.instance.hitTestInView(hit, at, viewId);
        final top = hit.path.firstOrNull?.target;
        if (top != own) return true;
      }
    }
    return false;
  }

  /// The row went far beyond the edge of the list: it is kept but not shown.
  static bool _offstage(RenderObject from) {
    for (RenderObject? o = from; o != null; o = o.parent) {
      if (o.parentData case SliverMultiBoxAdaptorParentData(keptAlive: true)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      Listener(key: _spot, behavior: HitTestBehavior.opaque, child: const SizedBox.expand());
}
