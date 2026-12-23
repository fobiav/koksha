// Invite links by which the system opens the app
// (`koksha://join?server=…&invite=…`): the sign-up screen opens on the server
// from the link with the code filled in. An invite to a server with channels
// leads to the "Servers" section when an account is open, a personal one to
// contacts.

import 'dart:async';
import 'dart:io' show File, Platform, Process;

import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../../core/accounts/accounts.dart';
import '../../../core/desktop/desktop.dart';
import '../../../core/messaging/messaging.dart';
import '../../../core/platform.dart';
import '../data/auth_repository.dart';

/// Reading a provider: `ref.read` or `container.read`.
typedef ProviderRead = T Function<T>(ProviderListenable<T> provider);

/// Open sign-up (or joining a server with channels) from the text of a link.
/// `false` if it is not an invite link.
bool openInviteLink(ProviderRead read, String text) {
  final link = read(authRepositoryProvider).parseInvite(text);
  if (link == null) return false;
  final space = link.space;
  if (space != null && read(clientProvider) != null) {
    read(pendingSpaceInviteProvider.notifier).set((space: space.space, code: space.code));
    return true;
  }
  final from = link.from;
  if (from != null && read(clientProvider) != null) {
    read(pendingFriendInviteProvider.notifier).set((from: from, code: link.invite));
    return true;
  }
  read(preferredServerProvider.notifier).registerOn((url: link.server, invite: link.invite));
  return true;
}

/// Listens to links from the system, including the one that started the app.
/// Connected in `SystemServices`.
final inviteLinksProvider = Provider<void>((ref) {
  if (isLinux) unawaited(registerLinuxScheme());
  final StreamSubscription<Uri> sub = AppLinks().uriLinkStream.listen((uri) {
    if (openInviteLink(ref.read, uri.toString())) ref.read(desktopShellProvider)?.show();
  }, onError: (_) {});
  ref.onDispose(sub.cancel);
});

/// The `.desktop` line for Linux: the app opens `koksha://`. On Windows
/// `windows/runner` writes the scheme, on Android the manifest does.
String linuxDesktopEntry(String executable) =>
    '[Desktop Entry]\n'
    'Type=Application\n'
    'Name=Koksha\n'
    'Exec="$executable" %u\n'
    'Terminal=false\n'
    'NoDisplay=true\n'
    'MimeType=x-scheme-handler/koksha;\n';

/// Register the app for `koksha://` for the current user
/// (`~/.local/share/applications`). Errors do not stop the app.
Future<void> registerLinuxScheme() async {
  const id = 'space.koksha.koksha.desktop';
  try {
    final home = Platform.environment['HOME'];
    if (home == null) return;
    final file = File('$home/.local/share/applications/$id');
    final entry = linuxDesktopEntry(Platform.resolvedExecutable);
    if (file.existsSync() && file.readAsStringSync() == entry) return;
    await file.parent.create(recursive: true);
    await file.writeAsString(entry);
    await Process.run('xdg-mime', ['default', id, 'x-scheme-handler/koksha']);
  } catch (_) {
    // No xdg-utils or folder: links simply will not open the app.
  }
}
