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

final _dir = Platform.environment['KOKSHA_PHASES']!;
void _say(String s) => File(
  '$_dir\\log.txt',
).writeAsStringSync('${DateTime.now().toIso8601String().substring(14, 23)} $s\n', mode: FileMode.append, flush: true);
Future<void> _pause(int ms) => Future<void>.delayed(Duration(milliseconds: ms));
Future<void> _phase(String s, [int ms = 6000]) async {
  _say('PHASE $s');
  File('$_dir\\phase.txt').writeAsStringSync(s, flush: true);
  await _pause(ms);
}

Future<void> _run(ProviderContainer c) async {
  final hidden = Platform.environment['KOKSHA_HIDDEN'] != null;
  c.listen(popupWindowProvider, (_, _) {});
  c.listen(appActiveProvider, (_, n) => _say('active $n'));
  final windows = c.read(appWindowsProvider.notifier);
  final main = mainWindow()!;
  final popups = c.read(popupsProvider.notifier);
  var n = 0;
  Future<void> popup(String when) async {
    popups.add(payload: '!${n++}', address: '', title: 'Anna', text: when);
    await _pause(1500);
    final o = c.read(appWindowsProvider).where((o) => o.target == const PopupWindowTarget()).firstOrNull;
    _say(
      '$when: open ${o != null} taken as active ${c.read(appActiveProvider)} focused ${main.isFocused} lifecycle ${WidgetsBinding.instance.lifecycleState} frames ${WidgetsBinding.instance.framesEnabled} views ${WidgetsBinding.instance.platformDispatcher.views.map((v) => v.physicalSize).join(' ')}',
    );
    await _phase('popup $when', 3500);
    popups.clear();
    await _pause(1500);
  }

  await _pause(3000);
  if (hidden) {
    await popup('started hidden');
    main.show();
    main.focus();
    await _pause(2500);
    _say('shown: taken as active ${c.read(appActiveProvider)} focused ${main.isFocused} lifecycle ${WidgetsBinding.instance.lifecycleState}');
    main.hide();
    await _pause(1500);
    await popup('shown and hidden again');
    return;
  }
  await _phase('main window');
  await popup('main window in front');
  _say('ASK behind');
  await _phase('behind', 3000);
  await popup('another program in front');
  main.minimize();
  await _pause(1500);
  await popup('minimized');
  await popup('minimized, second');
  main.restore();
  await _pause(1500);
  main.hide();
  await _pause(1500);
  await popup('in the tray');
  main.show();
  await _pause(1500);
  main.isFullScreen = true;
  await _phase('full screen', 3000);
  main.isFullScreen = false;
  await _phase('after the full screen');
  main.maximize();
  await _phase('maximized', 3000);
  main.unmaximize();
  await _phase('after maximizing');
  windows.open(const ChatWindowTarget('!smoke'), 'Chat');
  await _phase('chat window');
  windows.close(const ChatWindowTarget('!smoke'));
  windows.open(const StreamWindowTarget('smoke|A', screen: true), 'Stream');
  await _phase('stream window');
  windows.close(const StreamWindowTarget('smoke|A', screen: true));
  await _pause(1000);
  await _phase('drag', 25000);
}

Future<void> main() async {
  enableNativeWindows();
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    FlutterError.onError = (e) => _say('error ${e.exceptionAsString()}');
    await RustLib.init();
    final c = ProviderContainer(
      overrides: [clientProvider.overrideWithValue(null), currentSessionProvider.overrideWithValue(null)],
    );
    runApp(
      UncontrolledProviderScope(
        container: c,
        child: AppWindowsHost(
          child: Consumer(
            builder: (context, ref, _) => AppRoot(
              frame: ref.watch(mainWindowFrameProvider),
              home: const Center(child: AppText.title('Main window')),
            ),
          ),
        ),
      ),
    );
    unawaited(
      _run(c).catchError((Object e) => _say('error $e')).whenComplete(() async {
        await _phase('end', 500);
        exit(0);
      }),
    );
  }, (e, _) => _say('error $e'));
}
