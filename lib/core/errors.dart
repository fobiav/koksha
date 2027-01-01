// Texts of core errors for people, in one place for the whole app.

import 'package:material_ui/material_ui.dart' show BuildContext;

import '../l10n/l10n.dart';
import '../ui/kit/kit.dart';
import 'log.dart';
import 'rust/bridge/error.dart';

export 'rust/bridge/error.dart' show CoreError, CoreErrorKind, ErrorCode;

/// Error text. [api] refines the meaning of server codes for a given action
/// (for example, at sign-up `conflict` means "name taken").
String describeError(Object error, L10n l, {Map<ErrorCode, String> api = const {}}) {
  if (error is! CoreError) return l.errorUnknown;
  return switch (error.kind) {
    CoreErrorKind.invalidUrl => l.errorInvalidUrl,
    CoreErrorKind.network => l.errorNetwork,
    CoreErrorKind.notKoksha => l.errorNotKoksha,
    CoreErrorKind.invalidAddress => l.errorInvalidAddress,
    CoreErrorKind.crypto => l.errorCrypto,
    CoreErrorKind.registrationClosed => l.errorRegistrationClosed,
    CoreErrorKind.noServer => l.errorNoServer,
    CoreErrorKind.incompatible => l.errorIncompatible,
    CoreErrorKind.storage => l.errorStorage,
    CoreErrorKind.io => l.errorIo,
    CoreErrorKind.sshAuth => l.errorSshAuth,
    CoreErrorKind.hostKeyChanged => l.errorHostKeyChanged,
    CoreErrorKind.install => l.errorInstall(error.message),
    CoreErrorKind.host => l.errorHost(error.message),
    CoreErrorKind.portTaken => l.errorPortTaken(error.message),
    CoreErrorKind.notRelay => l.errorNotRelay,
    CoreErrorKind.record => l.errorRecord,
    CoreErrorKind.p2P => l.errorP2p(error.message),
    CoreErrorKind.extension_ => l.errorExtension(error.message),
    CoreErrorKind.api => switch (error.apiCode) {
      final code? when api.containsKey(code) => api[code]!,
      ErrorCode.rateLimited => l.errorRateLimited,
      ErrorCode.unauthorized => l.errorUnauthorized,
      ErrorCode.unavailable => l.errorUnavailable,
      ErrorCode.gone => switch (error.movedTo) {
        final to? => l.errorMovedTo(to),
        null => l.errorGone,
      },
      final code => l.errorApi(code?.name ?? '?'),
    },
  };
}

/// Show an error as a short message.
void showError(BuildContext context, Object error, {Map<ErrorCode, String> api = const {}}) {
  appLog.add(
    'Error',
    error is CoreError ? '${error.kind.name} ${error.apiCode?.name ?? ''} ${error.message}' : '$error',
  );
  showAppToast(context, describeError(error, L10n.of(context), api: api), tone: AppStatusTone.danger);
}
