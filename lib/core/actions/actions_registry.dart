// Action registry: all app actions in one list. A new action is a constant in
// the feature module + a line in [appActions].

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../features/chats/state/chat_search.dart';
import 'app_action.dart';

/// All actions. The window hotkeys are built from them too.
final List<AppAction> appActions = [...navigationActions, searchAction];

/// Hotkeys of all actions that have them.
Map<ShortcutActivator, VoidCallback> shortcutsFor(WidgetRef ref) => {
  for (final a in appActions)
    if (a.shortcut != null) a.shortcut!: () => a.run(ref),
};
