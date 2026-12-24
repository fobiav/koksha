import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/accounts/accounts.dart';
import '../core/actions/actions_registry.dart';
import '../core/messaging/messaging.dart';
import '../core/platform.dart';
import '../core/settings/settings_registry.dart';
import '../core/settings/settings_store.dart';
import '../core/windows/windows.dart';
import '../features/auth/ui/auth_screen.dart';
import '../features/auth/ui/language_screen.dart';
import '../features/servers/state/host_server.dart';
import '../features/servers/ui/servers_screen.dart';
import '../features/update/ui/update_views.dart';
import '../l10n/l10n.dart';
import '../ui/kit/kit.dart';
import '../ui/theme/tokens.dart';
import 'app_root.dart';
import 'app_shell.dart';
import 'app_windows_host.dart';
import 'navigation.dart';

/// The main window and the separate windows next to it; hotkeys. Without
/// accounts (or when adding one more) it shows the login screen.
class KokshaApp extends ConsumerWidget {
  const KokshaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    final adding = ref.watch(addingAccountProvider);
    final languageAsked = watchSetting(ref, languageAskedSetting);
    final ownServer = ref.watch(ownServerSetupProvider);
    // The server on this computer starts again by itself unless it was stopped.
    if (isDesktop) ref.watch(hostProvider);
    void closeOwnServer() => ref.read(ownServerSetupProvider.notifier).set(false);
    void openOwnServer() => ref.read(ownServerSetupProvider.notifier).set(true);
    // The session was ended on another device: the account is removed from this
    // one.
    ref.listen(clientUpdatesProvider, (_, next) {
      final session = ref.read(currentSessionProvider);
      if (next.value?.update.kind == UpdateKind.loggedOut && session != null) {
        ref.read(accountsProvider.notifier).logout(session.address);
      }
    });
    return AppWindowsHost(
      child: AppRoot(
        frame: ref.watch(mainWindowFrameProvider),
        home: Material(
          type: MaterialType.transparency,
          child: AppBackHost(
            child: UpdateAnswers(
              child: switch (accounts) {
                // The first launch: the language, even before signing up.
                AsyncData(:final value) when value.isEmpty && !languageAsked => const LanguageScreen(),
                // Before the first account a person can set up their own server.
                AsyncData(:final value) when value.isEmpty && ownServer => ServersScreen(onClose: closeOwnServer),
                AsyncData(:final value) when value.isEmpty || adding => AuthScreen(
                  canCancel: !value.isEmpty,
                  onOwnServer: value.isEmpty ? openOwnServer : null,
                ),
                AsyncData() => CallbackShortcuts(
                  bindings: shortcutsFor(ref),
                  child: const Focus(autofocus: true, child: AppShell()),
                ),
                // Storage is unavailable: start with the login screen, saving will
                // show the error.
                AsyncError() => const AuthScreen(),
                _ => const _Splash(),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.tokens.colors.background,
    child: Center(child: AppText.title(L10n.of(context).appName)),
  );
}
