import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/accounts/accounts.dart';
import '../../../core/errors.dart';
import '../../../core/language.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../data/auth_repository.dart';
import '../state/auth_controller.dart';

enum _Mode { register, login, recover, restore }

/// Login screen: sign-up in two fields or login to an existing account. Shown
/// when there are no accounts or one more is being added.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.canCancel = false, this.onOwnServer});

  /// There are other accounts: one can go back without logging in.
  final bool canCancel;

  /// "Set up your own server" (only before the first account).
  final VoidCallback? onOwnServer;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  var _mode = _Mode.register;

  void _go(_Mode m) {
    ref.read(authControllerProvider.notifier).reset();
    setState(() => _mode = m);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    // An invite link came: go straight to sign-up on its server.
    ref.listen(preferredServerProvider, (_, next) {
      if (next != null && _mode != _Mode.register) _go(_Mode.register);
    });
    return AppWelcomeBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(t.space.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AppCard(
              padding: 28,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    alignment: Alignment.topRight,
                    children: [
                      Center(child: AppText.display(l.appName)),
                      if (widget.canCancel)
                        AppIconButton(
                          icon: AppIcons.close,
                          tooltip: l.authCancel,
                          onPressed: () {
                            ref.read(addingAccountProvider.notifier).set(false);
                            ref.read(preferredServerProvider.notifier).set(null);
                          },
                        ),
                    ],
                  ),
                  AppText.muted(l.authTagline, align: TextAlign.center),
                  const AppGap.l(),
                  if (_mode == _Mode.register || _mode == _Mode.login)
                    AppSegmented<_Mode>(
                      expand: true,
                      segments: [AppSegment(_Mode.login, l.authLogin), AppSegment(_Mode.register, l.authRegister)],
                      value: _mode,
                      onChanged: _go,
                    )
                  else
                    Row(
                      children: [
                        AppIconButton(icon: AppIcons.back, tooltip: l.authBack, onPressed: () => _go(_Mode.login)),
                        const AppGap.s(),
                        Expanded(child: AppText.heading(_mode == _Mode.recover ? l.recoverTitle : l.restoreTitle)),
                      ],
                    ),
                  const AppGap.l(),
                  switch (_mode) {
                    _Mode.register => const _RegisterForm(),
                    _Mode.login => _LoginForm(onForgot: () => _go(_Mode.recover), onRestore: () => _go(_Mode.restore)),
                    _Mode.recover => const _RecoverForm(),
                    _Mode.restore => const _RestoreForm(),
                  },
                  if (!widget.canCancel) ...[
                    const AppGap.m(),
                    AppSelect<String>(
                      value: ref.watch(localeProvider).languageCode,
                      options: [for (final x in languages) (x.code, x.name)],
                      onChanged: (code) => chooseLanguage(ref, code),
                    ),
                  ],
                  if (widget.onOwnServer != null) ...[
                    const AppGap.m(),
                    AppButton(
                      label: l.authOwnServer,
                      icon: AppIcons.server,
                      variant: AppButtonVariant.ghost,
                      onPressed: widget.onOwnServer,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String? _submitError(AsyncValue<void>? s, L10n l, Map<ErrorCode, String> api) =>
    s is AsyncError ? describeError(s.error, l, api: api) : null;

class _RegisterForm extends ConsumerStatefulWidget {
  const _RegisterForm();

  @override
  ConsumerState<_RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends ConsumerState<_RegisterForm> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _invite = TextEditingController();
  final _server = TextEditingController();
  var _editServer = false;

  @override
  void initState() {
    super.initState();
    _invite.text = ref.read(preferredServerProvider)?.invite ?? '';
    ref.listenManual(preferredServerProvider, (_, next) {
      final invite = next?.invite;
      if (invite != null) _invite.text = invite;
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _password, _invite, _server]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit(ServerChoice server) => ref
      .read(authControllerProvider.notifier)
      .register(server: server, username: _name.text, password: _password.text, invite: _invite.text);

  /// A server address or a whole invite link: both the server and the code are
  /// taken from the link.
  void _applyServer() {
    final text = _server.text.trim();
    if (text.isEmpty) return;
    final link = ref.read(authRepositoryProvider).parseInvite(text);
    if (link != null && link.invite.isNotEmpty) _invite.text = link.invite;
    ref.read(registrationServerProvider.notifier).change(link?.server ?? text);
    setState(() => _editServer = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final serverState = ref.watch(registrationServerProvider);
    final submit = ref.watch(authControllerProvider);
    final server = serverState.value;
    final ready = server != null && !serverState.isLoading && server.registration != RegistrationMode.closed;
    final name = _name.text.trim().toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_editServer) ...[
          AppTextField(
            controller: _server,
            label: l.authServer,
            hint: l.authServerOrLinkHint,
            keyboardType: TextInputType.url,
            autofocus: true,
            onSubmitted: (_) => _applyServer(),
          ),
          const AppGap.s(),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(label: l.authServerApply, onPressed: _applyServer),
          ),
        ] else
          Row(
            children: [
              Expanded(
                child: switch (serverState) {
                  AsyncLoading() => AppText.muted(l.authServerSearching),
                  AsyncError(:final error) => AppStatus(tone: AppStatusTone.danger, text: describeError(error, l)),
                  AsyncData(:final value) => AppText.muted(l.authServerLine(value.domain)),
                },
              ),
              AppButton(
                label: l.authServerChange,
                variant: AppButtonVariant.ghost,
                icon: AppIcons.edit,
                onPressed: () => setState(() => _editServer = true),
              ),
            ],
          ),
        if (server?.registration == RegistrationMode.closed) ...[
          const AppGap.s(),
          AppStatus(tone: AppStatusTone.warning, text: l.errorRegistrationClosed),
        ],
        const AppGap.m(),
        AppTextField(
          controller: _name,
          label: l.authUsername,
          hint: l.authUsernameHint,
          helper: server != null && name.isNotEmpty ? l.authAddressPreview('$name@${server.domain}') : null,
          onChanged: (_) => setState(() {}),
        ),
        if (server?.registration == RegistrationMode.invite) ...[
          const AppGap.m(),
          AppTextField(controller: _invite, label: l.authInvite, hint: l.authInviteHint),
        ],
        const AppGap.m(),
        AppTextField(
          controller: _password,
          label: l.authPassword,
          password: true,
          helper: l.authPasswordWarning,
          onSubmitted: ready ? (_) => _submit(server) : null,
          error: _submitError(submit, l, {
            ErrorCode.conflict: l.authNameTaken,
            ErrorCode.forbidden: l.authInviteWrong,
            ErrorCode.badRequest: l.authBadInput,
          }),
        ),
        const AppGap.l(),
        AppButton(
          label: l.authCreate,
          variant: AppButtonVariant.primary,
          expand: true,
          busy: submit is AsyncLoading,
          onPressed: ready ? () => _submit(server) : null,
        ),
      ],
    );
  }
}

class _LoginForm extends ConsumerStatefulWidget {
  const _LoginForm({required this.onForgot, required this.onRestore});

  final VoidCallback onForgot;
  final VoidCallback onRestore;

  @override
  ConsumerState<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends ConsumerState<_LoginForm> {
  final _login = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => ref.read(authControllerProvider.notifier).login(login: _login.text, password: _password.text);

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final submit = ref.watch(authControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _login,
          label: l.authLoginField,
          hint: l.authLoginHint(ref.read(authRepositoryProvider).defaultServer),
          autofocus: true,
        ),
        const AppGap.m(),
        AppTextField(
          controller: _password,
          label: l.authPassword,
          password: true,
          onSubmitted: (_) => _submit(),
          error: _submitError(submit, l, {ErrorCode.unauthorized: l.authWrongPassword}),
        ),
        const AppGap.l(),
        AppButton(
          label: l.authLoginSubmit,
          variant: AppButtonVariant.primary,
          expand: true,
          busy: submit is AsyncLoading,
          onPressed: _submit,
        ),
        const AppGap.s(),
        AppButton(label: l.authForgot, variant: AppButtonVariant.ghost, onPressed: widget.onForgot),
        AppButton(label: l.authRestore, variant: AppButtonVariant.ghost, onPressed: widget.onRestore),
      ],
    );
  }
}

/// "Forgot password?": address, 12-word phrase and a new password.
class _RecoverForm extends ConsumerStatefulWidget {
  const _RecoverForm();

  @override
  ConsumerState<_RecoverForm> createState() => _RecoverFormState();
}

class _RecoverFormState extends ConsumerState<_RecoverForm> {
  final _login = TextEditingController();
  final _phrase = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    for (final c in [_login, _phrase, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() => ref
      .read(authControllerProvider.notifier)
      .recoverWithPhrase(login: _login.text, phrase: _phrase.text, newPassword: _password.text);

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final submit = ref.watch(authControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.muted(l.recoverHelp),
        const AppGap.m(),
        AppTextField(
          controller: _login,
          label: l.authLoginField,
          hint: l.authLoginHint(ref.read(authRepositoryProvider).defaultServer),
          autofocus: true,
        ),
        const AppGap.m(),
        AppTextField(
          controller: _phrase,
          label: l.recoveryPhrase,
          hint: l.recoveryPhraseHint,
          minLines: 2,
          maxLines: 3,
        ),
        const AppGap.m(),
        AppTextField(
          controller: _password,
          label: l.authNewPassword,
          password: true,
          helper: l.authPasswordWarning,
          onSubmitted: (_) => _submit(),
          error: _submitError(submit, l, {
            ErrorCode.unauthorized: l.recoverWrongPhrase,
            ErrorCode.notFound: l.recoverWrongPhrase,
          }),
        ),
        const AppGap.l(),
        AppButton(
          label: l.recoverSubmit,
          variant: AppButtonVariant.primary,
          expand: true,
          busy: submit is AsyncLoading,
          onPressed: _submit,
        ),
      ],
    );
  }
}

/// Restoring on the backup server: the home server is gone.
class _RestoreForm extends ConsumerStatefulWidget {
  const _RestoreForm();

  @override
  ConsumerState<_RestoreForm> createState() => _RestoreFormState();
}

class _RestoreFormState extends ConsumerState<_RestoreForm> {
  final _server = TextEditingController();
  final _old = TextEditingController();
  final _secret = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  var _kind = RestoreSecretKind.password;

  @override
  void dispose() {
    for (final c in [_server, _old, _secret, _name, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() => ref
      .read(authControllerProvider.notifier)
      .restore(
        backupServer: _server.text,
        oldAddress: _old.text,
        kind: _kind,
        secret: _secret.text,
        username: _name.text,
        password: _password.text,
      );

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final submit = ref.watch(authControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.muted(l.restoreHelp),
        const AppGap.m(),
        AppTextField(
          controller: _server,
          label: l.restoreServer,
          hint: l.authServerHint,
          keyboardType: TextInputType.url,
          autofocus: true,
        ),
        const AppGap.m(),
        AppTextField(controller: _old, label: l.restoreOldAddress, hint: l.restoreOldAddressHint),
        const AppGap.m(),
        AppSegmented<RestoreSecretKind>(
          segments: [
            AppSegment(RestoreSecretKind.password, l.restoreByPassword),
            AppSegment(RestoreSecretKind.phrase, l.restoreByPhrase),
          ],
          value: _kind,
          onChanged: (k) => setState(() => _kind = k),
        ),
        const AppGap.m(),
        if (_kind == RestoreSecretKind.password)
          AppTextField(controller: _secret, label: l.restoreOldPassword, password: true)
        else
          AppTextField(
            controller: _secret,
            label: l.recoveryPhrase,
            hint: l.recoveryPhraseHint,
            minLines: 2,
            maxLines: 3,
          ),
        const AppGap.m(),
        AppTextField(controller: _name, label: l.authUsername, hint: l.authUsernameHint, helper: l.restoreNameHelp),
        const AppGap.m(),
        AppTextField(
          controller: _password,
          label: l.authNewPassword,
          password: true,
          helper: l.authPasswordWarning,
          onSubmitted: (_) => _submit(),
          error: _submitError(submit, l, {
            ErrorCode.unauthorized: l.restoreWrongSecret,
            ErrorCode.notFound: l.restoreNoCopy,
            ErrorCode.conflict: l.authNameTaken,
          }),
        ),
        const AppGap.l(),
        AppButton(
          label: l.restoreSubmit,
          variant: AppButtonVariant.primary,
          expand: true,
          busy: submit is AsyncLoading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
