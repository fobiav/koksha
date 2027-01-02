// The drawings over the screen I share, as a transparent page for OBS and the like: with the
// extension "Koksha->OBS", or another one that has the same right. The core serves the page
// (`rust/src/page`) only to this computer, by a link that stays the same.

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/kit/kit.dart' show DrawBoard;

import '../extensions/extensions.dart';
import '../rust/bridge/api/drawings_page.dart' as core;
import '../rust/bridge/api/overlay.dart' show OverlayPart;
import '../settings/settings_store.dart';
import 'calls.dart';
import 'screen_overlay.dart';

/// The functions of the core; tests put in their own.
class DrawingsPageCore {
  const DrawingsPageCore();

  int? open(int port, String key) => core.drawingsPageOpen(port: port, key: key);

  /// How many programs show the page.
  Stream<int> watched() => core.drawingsPageWatched();
  void show(OverlayPart part) => core.drawingsPageShow(change: part);
  void clear() => core.drawingsPageClear();
  void close() => core.drawingsPageClose();
}

final drawingsPageCoreProvider = Provider<DrawingsPageCore>((_) => const DrawingsPageCore());

class DrawingsPage {
  const DrawingsPage({required this.port, required this.key, required this.served, this.watched = false});

  final int port;
  final String key;

  /// `false`: another program has taken the port.
  final bool served;

  /// Some program shows the page now.
  final bool watched;

  String get link => 'http://127.0.0.1:$port/$key';
}

/// The page while an extension wants it, otherwise `null`. Lives as long as the app runs.
class DrawingsPageController extends Notifier<DrawingsPage?> {
  static const _key = 'obs.link';
  static const _port = 47810;
  static const _letters = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';

  (ScreenSource, DrawBoard)? _shared;
  BoardFeed? _feed;

  DrawingsPageCore get _core => ref.read(drawingsPageCoreProvider);

  @override
  DrawingsPage? build() {
    final wanted = ref.watch(
      extensionsProvider.select((s) => s.running.any((e) => e.permissions.contains(ExtensionPermission.drawingsLocal))),
    );
    if (!wanted) return null;
    final page = ref.watch(drawingsPageCoreProvider);
    final watched = page.watched().listen((n) {
      if (state case final s?) {
        state = DrawingsPage(port: s.port, key: s.key, served: s.served, watched: n > 0);
      }
    });
    ref.listen(sharedScreenProvider, (_, now) => _follow(now));
    ref.onDispose(() {
      unawaited(watched.cancel());
      _stop();
      page.close();
    });
    final saved = (ref.read(settingsBackendProvider).load()[_key] ?? '').split('/');
    final port = int.tryParse(saved.first);
    final opened = port == null || saved.length != 2 ? _renew() : _open(port, saved.last);
    _follow(ref.read(sharedScreenProvider));
    return opened;
  }

  /// A new link; the old one does not work any more.
  void change() {
    if (state case final now?) state = _renew(port: now.served ? now.port : 0);
    _stop();
    _follow(ref.read(sharedScreenProvider));
  }

  DrawingsPage _renew({int port = _port}) {
    final random = Random.secure();
    final key = List.generate(16, (_) => _letters[random.nextInt(_letters.length)]).join();
    // No one has the link yet: another port will do as well.
    var page = _open(port, key);
    if (!page.served) page = _open(0, key);
    if (page.served) {
      unawaited(ref.read(settingsBackendProvider).save(_key, '${page.port}/$key'));
    }
    return page;
  }

  DrawingsPage _open(int port, String key) {
    final opened = _core.open(port, key);
    return DrawingsPage(port: opened ?? port, key: key, served: opened != null);
  }

  void _stop() {
    _feed?.close();
    _feed = null;
    _shared = null;
  }

  void _follow((ScreenSource, DrawBoard)? shared) {
    if (shared == _shared) return;
    final page = _core;
    if (_shared != null) page.clear();
    _stop();
    _shared = shared;
    if (shared == null) return;
    final overlay = ref.read(screenOverlayProvider);
    _feed = BoardFeed(
      shared.$2,
      size: () => overlay.sizeOf(shared.$1),
      onStart: page.clear,
      onPart: page.show,
      format: ui.ImageByteFormat.rawStraightRgba,
    );
  }
}

final drawingsPageProvider = NotifierProvider<DrawingsPageController, DrawingsPage?>(DrawingsPageController.new);
