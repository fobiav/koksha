// App sections and navigation between them. A new section is a value in
// [AppSection] + an action in [navigationActions] + a screen in
// `app_shell.dart`.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/actions/app_action.dart';
import '../l10n/l10n.dart';
import '../ui/kit/kit.dart';

enum AppSection { chats, contacts, spaces, servers, settings, reports, showcase }

class NavigationState extends Notifier<AppSection> {
  @override
  AppSection build() => AppSection.chats;

  void open(AppSection s) => state = s;
}

/// Side panel tab: "Chats" or "Servers". Other sections open as a window on
/// top, the tab under them stays.
class SidebarTab extends Notifier<AppSection> {
  @override
  AppSection build() {
    ref.listen(navigationProvider, (_, next) {
      if (isTab(next)) state = next;
    });
    final now = ref.read(navigationProvider);
    return isTab(now) ? now : AppSection.chats;
  }

  static bool isTab(AppSection s) => s == AppSection.chats || s == AppSection.spaces;
}

final sidebarTabProvider = NotifierProvider<SidebarTab, AppSection>(SidebarTab.new);

final navigationProvider = NotifierProvider<NavigationState, AppSection>(NavigationState.new);

AppAction _open(
  AppSection s, {
  required String id,
  required IconData icon,
  required String Function(L10n) label,
  SingleActivator? shortcut,
}) => AppAction(
  id: id,
  icon: icon,
  label: label,
  shortcut: shortcut,
  run: (ref) => ref.read(navigationProvider.notifier).open(s),
);

/// The "open section" action for every section.
final Map<AppSection, AppAction> sectionActions = {
  AppSection.chats: _open(
    AppSection.chats,
    id: 'nav.chats',
    icon: AppIcons.home,
    label: (l) => l.navChats,
    shortcut: const SingleActivator(LogicalKeyboardKey.digit1, control: true),
  ),
  AppSection.contacts: _open(
    AppSection.contacts,
    id: 'nav.contacts',
    icon: AppIcons.contacts,
    label: (l) => l.navContacts,
    shortcut: const SingleActivator(LogicalKeyboardKey.digit2, control: true),
  ),
  AppSection.spaces: _open(
    AppSection.spaces,
    id: 'nav.spaces',
    icon: AppIcons.spaces,
    label: (l) => l.navSpaces,
    shortcut: const SingleActivator(LogicalKeyboardKey.digit3, control: true),
  ),
  AppSection.servers: _open(
    AppSection.servers,
    id: 'nav.servers',
    icon: AppIcons.server,
    label: (l) => l.navServers,
    shortcut: const SingleActivator(LogicalKeyboardKey.digit4, control: true),
  ),
  AppSection.settings: _open(
    AppSection.settings,
    id: 'nav.settings',
    icon: AppIcons.settings,
    label: (l) => l.navSettings,
    shortcut: const SingleActivator(LogicalKeyboardKey.comma, control: true),
  ),
  AppSection.showcase: _open(
    AppSection.showcase,
    id: 'nav.showcase',
    icon: AppIcons.showcase,
    label: (l) => l.navShowcase,
    shortcut: const SingleActivator(LogicalKeyboardKey.keyK, control: true, shift: true),
  ),
};

final List<AppAction> navigationActions = sectionActions.values.toList();

/// The own-server wizard was opened from the login screen (no account yet).
class OwnServerSetup extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final ownServerSetupProvider = NotifierProvider<OwnServerSetup, bool>(OwnServerSetup.new);
