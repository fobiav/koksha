// The screen does not turn off and the computer does not fall asleep while a call goes on.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';
import '../platform.dart';
import '../rust/bridge/api/app.dart' show keepScreenOn;
import '../settings/settings_registry.dart';
import '../settings/settings_store.dart';
import 'calls.dart';

/// Windows is asked by the core, the others by their runners (`linux/runner/my_application.cc`,
/// `android/.../PhoneCall.kt`).
Future<void> _keep(bool on) async {
  const channel = MethodChannel('koksha/screen');
  try {
    if (isWindows) {
      if (!keepScreenOn(enabled: on)) appLog.add('Call', 'the system did not take the request about the screen');
    } else {
      await channel.invokeMethod<void>('keepOn', on);
    }
  } catch (e) {
    appLog.error('Call (the screen)', e);
  }
}

/// Replaced in tests.
final keepScreenOnProvider = Provider<Future<void> Function(bool on)>((ref) => _keep);

/// Lives as long as the app runs.
final screenAwakeProvider = Provider<void>((ref) {
  final on = ref.watch(activeCallProvider.select((c) => c != null)) && readSetting(ref, screenAwakeSetting);
  if (!on) return;
  final keep = ref.read(keepScreenOnProvider);
  unawaited(keep(true));
  ref.onDispose(() => unawaited(keep(false)));
});
