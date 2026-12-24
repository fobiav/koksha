// Opening a file with a program of the system.

import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';

import 'platform.dart';

// The plugin loses its link on a phone when the window was closed and the app
// went on without it, so there the app opens files itself (`FileOpener.kt`).
const _phone = MethodChannel('koksha/open');

Future<void> openFile(String path, {required String mime}) async {
  if (isAndroid) {
    await _phone.invokeMethod<void>('open', {'path': path, 'mime': mime});
  } else {
    await OpenFilex.open(path, type: mime);
  }
}
