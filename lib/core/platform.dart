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

@visibleForTesting
set debugWindowsOverride(bool? v) => _windowsOverride = v;

/// The system and its version, for reports about errors: "Windows 11 Pro 10.0 (Build 22631)".
String get systemVersion {
  final version = Platform.operatingSystemVersion.replaceAll('"', '');
  final name = Platform.operatingSystem;
  return version.toLowerCase().startsWith(name) ? version : '$name $version';
}

bool? _linuxOverride;

bool get isLinux => _linuxOverride ?? (!kIsWeb && Platform.isLinux);

@visibleForTesting
set debugLinuxOverride(bool? v) => _linuxOverride = v;

/// The app processes the voice itself before it goes to a call; elsewhere the system does it.
bool get processesVoice => isWindows || isLinux;
