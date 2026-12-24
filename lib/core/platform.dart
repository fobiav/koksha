// The platform the app runs on. The only place that asks `Platform`: the rest
// of the code looks here (tests can replace it).

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;

bool? _desktopOverride;

/// A desktop app (tray, autostart, closing to the tray).
bool get isDesktop => _desktopOverride ?? (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS));

bool? _phoneOverride;

bool get isAndroid => _phoneOverride ?? (!kIsWeb && Platform.isAndroid);

@visibleForTesting
set debugPhoneOverride(bool? v) => _phoneOverride = v;

@visibleForTesting
set debugDesktopOverride(bool? v) => _desktopOverride = v;

bool? _windowsOverride;

bool get isWindows => _windowsOverride ?? (!kIsWeb && Platform.isWindows);

/// Windows 10: before the rounded windows of 11.
final bool isWindows10 = !kIsWeb && Platform.isWindows && isWindows10Version(Platform.operatingSystemVersion);

/// [version] is like `"Windows 10 Pro" 10.0 (Build 19045)`.
@visibleForTesting
bool isWindows10Version(String version) {
  final build = int.tryParse(RegExp(r'Build (\d+)').firstMatch(version)?.group(1) ?? '');
  return build != null && build < 22000;
}

@visibleForTesting
set debugWindowsOverride(bool? v) => _windowsOverride = v;

bool get isLinux => !kIsWeb && Platform.isLinux;
