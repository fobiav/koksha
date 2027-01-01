import 'dart:async';

import 'package:koksha/core/platform.dart';

/// A test says itself which system it is about, whatever it runs on.
Future<void> testExecutable(FutureOr<void> Function() main) async {
  debugLinuxOverride = false;
  await main();
}
