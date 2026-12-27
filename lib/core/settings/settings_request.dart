// A request to open settings on a given section from anywhere. `AppShell` opens
// the settings window: only it knows about app sections.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'setting.dart';

class SettingsRequest extends Notifier<SettingsSection?> {
  @override
  SettingsSection? build() => null;

  void open(SettingsSection section) => state = section;

  /// Settings were closed.
  void clear() => state = null;
}

final settingsRequestProvider = NotifierProvider<SettingsRequest, SettingsSection?>(SettingsRequest.new);

/// The extension whose page the "Extensions" section opens with.
class ExtensionRequest extends Notifier<String?> {
  @override
  String? build() => null;

  void open(String id) => state = id;

  /// Gives the request away: the next time the section opens as usual.
  String? take() {
    final id = state;
    if (id != null) state = null;
    return id;
  }
}

final extensionRequestProvider = NotifierProvider<ExtensionRequest, String?>(ExtensionRequest.new);
