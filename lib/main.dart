import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/system_services.dart';
import 'core/desktop/desktop.dart';
import 'core/log.dart';
import 'core/platform.dart';
import 'core/rust/bridge/frb_generated.dart';
import 'core/settings/settings_store.dart';
import 'core/windows/native_windows.dart';

Future<void> main(List<String> args) async {
  if (isDesktop) enableNativeWindows();
  WidgetsFlutterBinding.ensureInitialized();
  appLog
    ..catchErrors()
    ..add('Start', Platform.operatingSystemVersion);
  unawaited(appLog.open());
  await RustLib.init();
  final settings = ThrottledSettingsBackend(await PrefsSettingsBackend.open());
  // With the --hidden switch (autostart) the window is not shown: on Windows
  // the launcher itself decides (windows/runner), other systems are handled
  // here.
  runApp(
    ProviderScope(
      overrides: [settingsBackendProvider.overrideWithValue(settings)],
      child: SystemServices(hidden: args.contains(hiddenArg), child: const KokshaApp()),
    ),
  );
}
