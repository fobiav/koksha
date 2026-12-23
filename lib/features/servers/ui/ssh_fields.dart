import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../data/deploy_repository.dart';

enum SshAuthKind { password, key }

/// Login fields for the VPS. The password and key live only in these fields.
class SshFieldsController {
  SshFieldsController({String host = '', int port = 22, String user = 'root'})
    : host = TextEditingController(text: host),
      port = TextEditingController(text: '$port'),
      user = TextEditingController(text: user);

  final TextEditingController host;
  final TextEditingController port;
  final TextEditingController user;
  final password = TextEditingController();
  final key = TextEditingController();
  final passphrase = TextEditingController();
  var kind = SshAuthKind.password;

  int? get portNumber {
    final p = int.tryParse(port.text.trim());
    return p != null && p > 0 && p < 65536 ? p : null;
  }

  /// Error text or `null` if everything is filled in.
  String? validate(L10n l, {bool address = true}) {
    if (address && host.text.trim().isEmpty) return l.serversNeedHost;
    if (address && portNumber == null) return l.serversBadPort;
    if (address && user.text.trim().isEmpty) return l.serversNeedUser;
    if (kind == SshAuthKind.password && password.text.isEmpty) return l.serversNeedPassword;
    if (kind == SshAuthKind.key && key.text.trim().isEmpty) return l.serversNeedKey;
    return null;
  }

  SshLogin login({String? hostKey}) => SshLogin(
    host: host.text.trim(),
    port: portNumber ?? 22,
    user: user.text.trim(),
    password: kind == SshAuthKind.password ? password.text : null,
    keyPem: kind == SshAuthKind.key ? key.text.trim() : null,
    keyPassphrase: kind == SshAuthKind.key && passphrase.text.isNotEmpty ? passphrase.text : null,
    hostKey: hostKey,
  );

  void dispose() {
    for (final c in [host, port, user, password, key, passphrase]) {
      c.dispose();
    }
  }
}

class SshFields extends StatefulWidget {
  const SshFields({super.key, required this.controller, this.address = true, this.error, this.onSubmitted});

  final SshFieldsController controller;

  /// Show address, port and user (a known server already has them).
  final bool address;
  final String? error;
  final VoidCallback? onSubmitted;

  @override
  State<SshFields> createState() => _SshFieldsState();
}

class _SshFieldsState extends State<SshFields> {
  SshFieldsController get c => widget.controller;

  Future<void> _pickKey() async {
    final path = (await FilePicker.pickFiles()).firstOrNull?.path;
    if (path == null) return;
    try {
      final text = await File(path).readAsString();
      if (mounted) setState(() => c.key.text = text);
    } catch (_) {
      if (mounted) showAppToast(context, L10n.of(context).errorIo, tone: AppStatusTone.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.address) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: AppTextField(
                  controller: c.host,
                  label: l.serversHost,
                  hint: l.serversHostHint,
                  keyboardType: TextInputType.url,
                  autofocus: true,
                ),
              ),
              const AppGap.s(),
              Expanded(
                child: AppTextField(controller: c.port, label: l.serversPort, keyboardType: TextInputType.number),
              ),
            ],
          ),
          const AppGap.m(),
          AppTextField(controller: c.user, label: l.serversUser),
          const AppGap.m(),
        ],
        AppSegmented<SshAuthKind>(
          segments: [
            AppSegment(SshAuthKind.password, l.serversAuthPassword),
            AppSegment(SshAuthKind.key, l.serversAuthKey),
          ],
          value: c.kind,
          onChanged: (k) => setState(() => c.kind = k),
        ),
        const AppGap.m(),
        if (c.kind == SshAuthKind.password)
          AppTextField(
            controller: c.password,
            label: l.serversPassword,
            password: true,
            autofocus: !widget.address,
            helper: l.serversSecretHelper,
            error: widget.error,
            onSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
          )
        else ...[
          AppTextField(
            controller: c.key,
            label: l.serversKey,
            hint: l.serversKeyHint,
            maxLines: 4,
            minLines: 3,
            helper: l.serversSecretHelper,
          ),
          const AppGap.s(),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: l.serversKeyPick,
              icon: AppIcons.key,
              variant: AppButtonVariant.ghost,
              onPressed: _pickKey,
            ),
          ),
          const AppGap.s(),
          AppTextField(
            controller: c.passphrase,
            label: l.serversKeyPassphrase,
            password: true,
            error: widget.error,
            onSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
          ),
        ],
      ],
    );
  }
}

/// Ask for the password or key of a known server. `null` if cancelled.
Future<SshLogin?> askLogin(
  BuildContext context, {
  required String host,
  required int port,
  required String user,
  required String hostKey,
}) async {
  final l = L10n.of(context);
  final c = SshFieldsController(host: host, port: port, user: user);
  String? error;
  try {
    return await showAppDialog<SshLogin>(
      context,
      title: l.serversLoginTitle('$user@$host'),
      content: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          void submit() {
            final e = c.validate(l, address: false);
            if (e != null) return setState(() => error = e);
            Navigator.of(ctx).pop(c.login(hostKey: hostKey));
          }

          return SshFields(controller: c, address: false, error: error, onSubmitted: submit);
        },
      ),
      actions: (ctx) => [
        AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
        AppButton(
          label: l.serversContinue,
          variant: AppButtonVariant.primary,
          onPressed: () {
            final e = c.validate(l, address: false);
            if (e != null) {
              showAppToast(ctx, e, tone: AppStatusTone.warning);
              return;
            }
            Navigator.of(ctx).pop(c.login(hostKey: hostKey));
          },
        ),
      ],
    );
  } finally {
    // The fields may still be drawn while the window is closing.
    WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
  }
}
