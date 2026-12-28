// A web page inside the app window (YouTube clips): a system window that the
// core holds over a place in the interface. Windows only so far.

import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../platform.dart';
import '../rust/bridge/api/web.dart' as bridge;

/// An open page.
abstract interface class WebSurface {
  /// [rect] is the place from the window corner in screen pixels; [clip] is the
  /// visible vertical part (from the top of the page).
  void place(Rect rect, ({double top, double bottom}) clip, {required bool visible});
  bool get failed;
  void close();
}

abstract interface class WebBackend {
  /// `null`: pages cannot be shown inside the app here.
  Future<WebSurface?> open(String url, {required String referer});
}

class CoreWebBackend implements WebBackend {
  const CoreWebBackend();

  @override
  Future<WebSurface?> open(String url, {required String referer}) async {
    if (!isWindows || !await bridge.webSupported()) return null;
    final dir = await getApplicationSupportDirectory();
    final page = bridge.WebPage.open(url: url, referer: referer, dataDir: '${dir.path}\\web');
    return page == null ? null : _CoreSurface(page);
  }
}

class _CoreSurface implements WebSurface {
  _CoreSurface(this._page);

  final bridge.WebPage _page;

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
  bool get failed => _page.failed();

  @override
  void close() => _page.dispose();
}

final webBackendProvider = Provider<WebBackend>((ref) => const CoreWebBackend());

/// A place for the page: follows its own position and moves the page along. The
/// page closes together with it; if it did not open, [onFailed].
class WebSurfaceView extends StatefulWidget {
  const WebSurfaceView({super.key, required this.surface, required this.onFailed});

  final WebSurface surface;
  final VoidCallback onFailed;

  @override
  State<WebSurfaceView> createState() => _WebSurfaceViewState();
}

class _WebSurfaceViewState extends State<WebSurfaceView> {
  Timer? _check;

  @override
  void initState() {
    super.initState();
    _follow(Duration.zero);
    _check = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!widget.surface.failed) return;
      _check?.cancel();
      widget.onFailed();
    });
  }

  @override
  void dispose() {
    _check?.cancel();
    widget.surface.close();
    super.dispose();
  }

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
    if (!current || _offstage(box)) {
      return widget.surface.place(Rect.zero, (top: 0, bottom: 0), visible: false);
    }
    final view = View.of(context);
    final k = view.devicePixelRatio;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    var clip = rect;
    final list = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (list is RenderBox && list.hasSize) clip = rect.intersect(list.localToGlobal(Offset.zero) & list.size);
    // The page is a system window over the app: it would cover a menu or a panel that opens
    // over this place, so it hides while anything lies on it.
    if (_covered(clip, view.viewId)) return widget.surface.place(Rect.zero, (top: 0, bottom: 0), visible: false);
    widget.surface.place(Rect.fromLTWH(rect.left * k, rect.top * k, rect.width * k, rect.height * k), (
      top: (clip.top - rect.top) * k,
      bottom: (clip.bottom - rect.top) * k,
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
