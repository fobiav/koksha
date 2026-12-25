// Checks separate windows on a real system (not in tests: there are no windows there). Built
// instead of `main.dart`:
//
//   flutter build windows --release -t tool/windows_smoke.dart
//
// The app opens a chat window and a stream window by itself, checks them and writes the result to
// the file from KOKSHA_SMOKE_OUT; the exit code is 0 or 1.

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koksha/app/app_root.dart';
import 'package:koksha/app/app_windows_host.dart';
import 'package:koksha/core/accounts/accounts.dart';
import 'package:koksha/core/messaging/messaging.dart';
import 'package:koksha/core/notifications/notifications.dart';
import 'package:koksha/core/rust/bridge/frb_generated.dart';
import 'package:koksha/core/windows/native_windows.dart';
import 'package:koksha/core/windows/windows.dart';
import 'package:koksha/ui/kit/kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi/nativeapi.dart' as na;

/// Where the result goes; files beside it tell when to take a picture of the screen.
final _out = Platform.environment['KOKSHA_SMOKE_OUT'];
final _log = StringBuffer();
var _failed = false;

void _check(String what, bool ok) {
  _log.writeln('${ok ? 'ok  ' : 'FAIL'} $what');
  _failed |= !ok;
}

Future<void> _pause([int ms = 1500]) => Future<void>.delayed(Duration(milliseconds: ms));

int _count<T extends Widget>() {
  var n = 0;
  void visit(Element e) {
    if (e.widget is T) n++;
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return n;
}

Future<void> _run(ProviderContainer c) async {
  const chat = ChatWindowTarget('!smoke');
  const stream = StreamWindowTarget('smoke|A', screen: true);
  final windows = c.read(appWindowsProvider.notifier);
  OpenWindow? opened(WindowTarget t) => c.read(appWindowsProvider).where((o) => o.target == t).firstOrNull;
  int views() => WidgetsBinding.instance.platformDispatcher.views.length;

  await _pause();
  _check('separate windows are available', windows.available);
  _check('one window at first', views() == 1);

  // Notifications in the corner, with the main window in the tray.
  const popup = PopupWindowTarget();
  c.listen(popupWindowProvider, (_, _) {});
  final main = na.WindowManager.instance.getCurrent();
  main?.hide();
  await _pause();
  final popups = c.read(popupsProvider.notifier);
  c.listen(appActiveProvider, (_, on) {
    if (on) popups.clear();
  });
  // One, several at once, then again: the app must not take itself for one in front after the first.
  for (final (round, names) in const [
    ['Anna'],
    ['Anna', 'Boris', 'Anna'],
    ['Boris'],
  ].indexed) {
    final n = round + 1;
    for (final (i, name) in names.indexed) {
      final seen = c.read(appActiveProvider.notifier).check() || c.read(activeWindowProvider) != null;
      final state = WidgetsBinding.instance.lifecycleState?.name;
      _check('$n.${i + 1}: the app knows it is not in front (state of the app: $state)', !seen);
      popups.add(payload: '!$name', address: '', title: name, text: 'Message ${i + 1}: shall we go tomorrow?');
      await _pause(400);
    }
    await _pause();
    _check('$n: notification window is open', views() == 2 && opened(popup) != null);
    _check('$n: ${names.length} cards are drawn', _count<AppNoticeCard>() == names.length);
    _check('$n: notifications do not take the focus', !(opened(popup)?.active ?? true));
    // Notifications are left out of screenshots.
    for (final w in na.WindowManager.instance.getAll()) {
      w.setContentProtection(false);
    }
    await _pause(300);
    if (_out case final out?) File('$out.shot$n').writeAsStringSync('');
    await _pause(8000);
    _check('$n: notifications go away by themselves', views() == 1 && opened(popup) == null);
  }
  // The main window comes back while a notification hangs.
  popups.add(payload: '!Anna', address: '', title: 'Anna', text: 'Still here');
  await _pause(2000);
  main?.show();
  main?.focus();
  await _pause();
  _check('notifications go away when the app is in front', views() == 1 && opened(popup) == null);

  windows.open(chat, 'Chat');
  await _pause();
  _check('chat window is open', views() == 2 && opened(chat) != null);
  _check('chat window has focus', opened(chat)?.active ?? false);
  windows.setOnTop(chat, true);
  windows.open(stream, 'Stream');
  await _pause();
  _check('stream window is open', views() == 3);
  _check('focus moved to the stream', (opened(stream)?.active ?? false) && !(opened(chat)?.active ?? true));
  windows.open(chat, 'Chat');
  await _pause();
  _check('opening again brings the window forward', views() == 3 && (opened(chat)?.active ?? false));
  // A pause for a screenshot.
  await _pause(6000);
  windows.close(stream);
  await _pause();
  _check('stream is closed', views() == 2 && opened(stream) == null);
  windows.close(chat);
  await _pause();
  _check('chat is closed, the main window stays', views() == 1 && c.read(appWindowsProvider).isEmpty);
}

void main() {
  enableNativeWindows();
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await RustLib.init();
    FlutterError.onError = (e) => _check('Flutter error: ${e.exceptionAsString()}', false);
    final c = ProviderContainer(
      overrides: [clientProvider.overrideWithValue(null), currentSessionProvider.overrideWithValue(null)],
    );
    runApp(
      UncontrolledProviderScope(
        container: c,
        child: const AppWindowsHost(
          child: AppRoot(home: Center(child: AppText.title('Main window'))),
        ),
      ),
    );
    unawaited(_run(c).catchError((Object e) => _check('$e', false)).whenComplete(_finish));
  }, (e, _) => _check('$e', false));
}

void _finish() {
  if (_out case final out?) File(out).writeAsStringSync(_log.toString(), flush: true);
  stdout.write(_log);
  exit(_failed ? 1 : 0);
}
