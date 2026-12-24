import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../data/security_repository.dart';
import '../state/security_state.dart';
import 'delete_account.dart';

/// The "Security" settings section: recovery phrase, backup server, moving.
class SecurityPanel extends ConsumerWidget {
  const SecurityPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final status = ref.watch(accountStatusProvider);
    final st = status.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (status is AsyncError)
              AppStatus(tone: AppStatusTone.danger, text: describeError(status.error!, l))
            else ...[
              AppSettingRow(
                title: l.recoveryTitle,
                description: st == null ? null : (st.recovery ? l.recoveryOn : l.recoveryOff),
                control: Wrap(
                  spacing: context.tokens.space.xs,
                  children: [
                    AppButton(
                      label: st?.recovery == true ? l.recoveryReplace : l.recoveryEnable,
                      variant: AppButtonVariant.secondary,
                      onPressed: st == null ? null : () => _enableRecovery(context, ref),
                    ),
                    if (st?.recovery == true)
                      AppButton(
                        label: l.recoveryDisable,
                        variant: AppButtonVariant.ghost,
                        onPressed: () => _disableRecovery(context, ref),
                      ),
                  ],
                ),
              ),
              AppSettingRow(
                title: l.backupServerTitle,
                description: switch (st) {
                  null => null,
                  AccountStatus(backupServer: null, backupAuto: true) => l.backupServerSearching,
                  AccountStatus(backupServer: null) => l.backupServerNone,
                  AccountStatus(:final backupServer?, backupSyncedAt: final at?) => l.backupServerSynced(
                    backupServer,
                    '${formatShortDate(at.toInt(), l)} ${formatTime(at.toInt())}',
                  ),
                  AccountStatus(:final backupServer?) => l.backupServerPending(backupServer),
                },
                control: AppButton(
                  label: st?.backupServer == null ? l.backupServerChoose : l.backupServerChange,
                  variant: AppButtonVariant.secondary,
                  onPressed: st == null
                      ? null
                      : () => _backupServer(context, ref, st.backupServer, auto: st.backupAuto),
                ),
              ),
            ],
            AppSettingRow(
              title: l.moveTitle,
              description: l.moveDescription,
              control: AppButton(
                label: l.moveOpen,
                variant: AppButtonVariant.secondary,
                onPressed: () => showMoveDialog(context, ref),
              ),
            ),
            AppSettingRow(
              title: l.accountDelete,
              description: l.accountDeleteHint,
              control: AppButton(
                label: l.accountDelete,
                variant: AppButtonVariant.danger,
                onPressed: () => showDeleteAccountDialog(context, ref),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Ask for the current password. `null` if the person changed their mind.
Future<String?> _askPassword(BuildContext context, String title, String? note) => showAppDialog<String>(
  context,
  title: title,
  content: (ctx) => _PasswordPrompt(note: note),
);

/// The field and buttons of the window in one widget: the field lives while the
/// window is open.
class _PasswordPrompt extends StatefulWidget {
  const _PasswordPrompt({this.note});

  final String? note;

  @override
  State<_PasswordPrompt> createState() => _PasswordPromptState();
}

class _PasswordPromptState extends State<_PasswordPrompt> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _done() {
    if (_password.text.isNotEmpty) Navigator.of(context).pop(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.note case final note?) ...[AppText.muted(note), const AppGap.m()],
        AppTextField(
          controller: _password,
          label: l.authPassword,
          password: true,
          autofocus: true,
          onSubmitted: (_) => _done(),
        ),
        const AppGap.l(),
        _DialogButtons(
          children: [
            AppButton(
              label: l.authCancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(label: l.securityContinue, onPressed: _done),
          ],
        ),
      ],
    );
  }
}

/// Buttons at the bottom right of the window.
class _DialogButtons extends StatelessWidget {
  const _DialogButtons({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.end,
    spacing: context.tokens.space.s,
    runSpacing: context.tokens.space.s,
    children: children,
  );
}

Map<ErrorCode, String> _passwordErrors(L10n l) => {ErrorCode.unauthorized: l.securityWrongPassword};

Future<void> _enableRecovery(BuildContext context, WidgetRef ref) async {
  final l = L10n.of(context);
  final password = await _askPassword(context, l.recoveryTitle, l.recoveryEnableNote);
  if (password == null || !context.mounted) return;
  try {
    final phrase = await ref.read(securityControllerProvider).enableRecovery(password);
    if (context.mounted) await showPhraseDialog(context, phrase);
  } catch (e) {
    if (context.mounted) showError(context, e, api: _passwordErrors(l));
  }
}

Future<void> _disableRecovery(BuildContext context, WidgetRef ref) async {
  final l = L10n.of(context);
  final password = await _askPassword(context, l.recoveryDisable, l.recoveryDisableNote);
  if (password == null || !context.mounted) return;
  try {
    await ref.read(securityControllerProvider).disableRecovery(password);
    if (context.mounted) showAppToast(context, l.recoveryDisabled, tone: AppStatusTone.success);
  } catch (e) {
    if (context.mounted) showError(context, e, api: _passwordErrors(l));
  }
}

/// The phrase is shown once: it exists nowhere else.
Future<void> showPhraseDialog(BuildContext context, String phrase) {
  final l = L10n.of(context);
  final words = phrase.split(' ');
  return showAppDialog<void>(
    context,
    title: l.recoveryPhrase,
    content: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppStatus(tone: AppStatusTone.warning, text: l.recoveryPhraseOnce),
        const AppGap.m(),
        Wrap(
          spacing: ctx.tokens.space.s,
          runSpacing: ctx.tokens.space.s,
          children: [for (var i = 0; i < words.length; i++) AppChip(label: '${i + 1}. ${words[i]}')],
        ),
      ],
    ),
    actions: (ctx) => [
      AppButton(
        label: l.recoveryCopy,
        icon: AppIcons.copy,
        variant: AppButtonVariant.ghost,
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: phrase));
          if (ctx.mounted) showAppToast(ctx, l.recoveryCopied, tone: AppStatusTone.success);
        },
      ),
      AppButton(label: l.recoverySaved, onPressed: () => Navigator.of(ctx).pop()),
    ],
  );
}

/// Result of the backup server window: a new address or giving the backup up.
/// `auto`: the home server picks it.
typedef _BackupChoice = ({String? server, bool auto});

Future<void> _backupServer(BuildContext context, WidgetRef ref, String? current, {required bool auto}) async {
  final l = L10n.of(context);
  final choice = await showAppDialog<_BackupChoice>(
    context,
    title: l.backupServerTitle,
    content: (ctx) => _BackupServerPrompt(current: current, auto: auto),
  );
  if (choice == null) return;
  final target = choice.server;
  if (target != null && (target.isEmpty || target == current)) return;
  try {
    if (choice.auto) {
      await ref.read(securityControllerProvider).autoBackupServer();
      if (context.mounted) showAppToast(context, l.backupServerAutoOn, tone: AppStatusTone.success);
      return;
    }
    await ref.read(securityControllerProvider).setBackupServer(target);
    if (context.mounted) {
      showAppToast(
        context,
        target == null ? l.backupServerRemoved : l.backupServerSet(target),
        tone: AppStatusTone.success,
      );
    }
  } catch (e) {
    if (context.mounted) {
      showError(
        context,
        e,
        api: {ErrorCode.forbidden: l.backupServerRefused, ErrorCode.badRequest: l.backupServerRefused},
      );
    }
  }
}

/// The moving wizard: new server, the name there and the current password.
Future<void> showMoveDialog(BuildContext context, WidgetRef ref) async {
  await showAppDialog<void>(context, title: L10n.of(context).moveTitle, content: (ctx) => const _MoveForm());
}

class _MoveForm extends ConsumerStatefulWidget {
  const _MoveForm();

  @override
  ConsumerState<_MoveForm> createState() => _MoveFormState();
}

class _MoveFormState extends ConsumerState<_MoveForm> {
  final _server = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _invite = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_server, _name, _password, _invite]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l = L10n.of(context);
    if (_busy || _server.text.trim().isEmpty || _name.text.trim().isEmpty || _password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final out = await ref
          .read(securityControllerProvider)
          .move(
            server: _server.text.trim(),
            username: _name.text.trim(),
            password: _password.text,
            invite: _invite.text.trim().isEmpty ? null : _invite.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppToast(
        context,
        out.oldServerNotified ? l.moveDone(out.session.address) : l.moveDoneOldOffline(out.session.address),
        tone: AppStatusTone.success,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeError(
          e,
          l,
          api: {
            ErrorCode.conflict: l.authNameTaken,
            ErrorCode.forbidden: l.authInviteWrong,
            ErrorCode.unauthorized: l.securityWrongPassword,
          },
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.muted(l.moveHelp),
        const AppGap.m(),
        AppTextField(
          controller: _server,
          label: l.moveServer,
          hint: l.authServerHint,
          keyboardType: TextInputType.url,
          autofocus: true,
        ),
        const AppGap.m(),
        AppTextField(controller: _name, label: l.authUsername, hint: l.authUsernameHint),
        const AppGap.m(),
        AppTextField(controller: _invite, label: l.authInvite, hint: l.moveInviteHint),
        const AppGap.m(),
        AppTextField(
          controller: _password,
          label: l.authPassword,
          password: true,
          helper: l.movePasswordHelp,
          onSubmitted: (_) => _submit(),
          error: _error,
        ),
        const AppGap.l(),
        _DialogButtons(
          children: [
            AppButton(
              label: l.authCancel,
              variant: AppButtonVariant.ghost,
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
            ),
            AppButton(label: l.moveSubmit, variant: AppButtonVariant.primary, busy: _busy, onPressed: _submit),
          ],
        ),
      ],
    );
  }
}

class _BackupServerPrompt extends StatefulWidget {
  const _BackupServerPrompt({this.current, required this.auto});

  final String? current;

  /// Already picked by the home server.
  final bool auto;

  @override
  State<_BackupServerPrompt> createState() => _BackupServerPromptState();
}

class _BackupServerPromptState extends State<_BackupServerPrompt> {
  late final _server = TextEditingController(text: widget.current ?? '');

  @override
  void dispose() {
    _server.dispose();
    super.dispose();
  }

  void _save() {
    final v = _server.text.trim();
    if (v.isNotEmpty) Navigator.of(context).pop<_BackupChoice>((server: v, auto: false));
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.muted(l.backupServerHelp),
        const AppGap.m(),
        AppTextField(
          controller: _server,
          label: l.authServer,
          hint: l.authServerHint,
          keyboardType: TextInputType.url,
          autofocus: true,
          onSubmitted: (_) => _save(),
        ),
        const AppGap.l(),
        _DialogButtons(
          children: [
            if (widget.current != null)
              AppButton(
                label: l.backupServerRemove,
                variant: AppButtonVariant.danger,
                onPressed: () => Navigator.of(context).pop<_BackupChoice>((server: null, auto: false)),
              ),
            if (!widget.auto)
              AppButton(
                label: l.backupServerAuto,
                onPressed: () => Navigator.of(context).pop<_BackupChoice>((server: null, auto: true)),
              ),
            AppButton(
              label: l.authCancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(label: l.profileSave, onPressed: _save),
          ],
        ),
      ],
    );
  }
}
