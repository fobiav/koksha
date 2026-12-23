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
