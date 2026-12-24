// App actions.
//
// Every action is described once: id, icon, title, hotkey and what to do.
// Buttons, menu items and hotkeys take the action from the registry instead of
// repeating it. So one action has the same icon, title and key everywhere.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';

/// Description of an action.
class AppAction {
  const AppAction({required this.id, required this.icon, required this.label, required this.run, this.shortcut});

  /// Unique id (`app.settings`, `chat.send` …).
  final String id;
  final IconData icon;

  /// Title from the localization file.
  final String Function(L10n l10n) label;

  /// Hotkey, if any.
  final ShortcutActivator? shortcut;

  /// Runs the action with access to the app state.
  final void Function(WidgetRef ref) run;
}
