// The close button of the main window.
//
// On Windows the runner reports it (`windows/runner/flutter_window.cpp`) and not
// the window library: with a single window listener the library starts to follow
// every window of the system and looks through all of them each time one is
// minimized, which made window animations of other programs jerky.

import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import '../rust/bridge/api/extensions.dart' show extensionsStarted;
import '../rust/bridge/api/update.dart' show exitWithin;

const _channel = MethodChannel('koksha/close');

/// Calls [hide] instead of closing [window] while [keep] is true.
void onCloseButton(Window window, {required bool Function() keep, required void Function() hide}) {
  if (!Platform.isWindows) {
    window.addListener((e) {
      if (e is WindowCloseRequestedEvent && keep()) {
        e.request.cancel();
        hide();
      }
    });
    return;
  }
  _channel.setMethodCallHandler((call) async {
    if (call.method == 'requested') keep() ? hide() : await closeWindow(window);
  });
  _channel.invokeMethod<void>('ask', true);
}

/// How long the app may take to close.
const _closing = Duration(seconds: 6);

/// Closes [window] for real, without asking. Drivers and libraries sometimes
/// never let go; such an app would stay in memory without a window, and it could
/// not be started again or updated. So it is ended when the time is over.
Future<void> closeWindow(Window window) async {
  exitWithin(ms: _closing.inMilliseconds);
  try {
    // It lived until it was closed: however short, the start was a good one.
    extensionsStarted();
  } catch (_) {
    // Extensions were not opened.
  }
  if (Platform.isWindows) await _channel.invokeMethod<void>('ask', false);
  window.close();
}
