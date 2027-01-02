import 'package:material_ui/material_ui.dart';

import '../../../core/rust/bridge/client/admin.dart' show ServerSettingKind;
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';

/// Name and explanation of a server setting; an unknown one (the server is
/// newer than the app) keeps its own.
({String title, String help}) serverSettingText(String key, String help, L10n l) =>
    switch (key.split('_').skip(1).join('_')) {
      'NAME' => (title: l.setName, help: l.setNameHelp),
      'REGISTRATION' => (title: l.setRegistration, help: l.setRegistrationHelp),
      'INVITE_CODE' => (title: l.setInvite, help: l.setInviteHelp),
      'FILE_MAX_MB' => (title: l.setFileMax, help: l.setFileMaxHelp),
      'FILE_QUOTA_MB' => (title: l.setFileQuota, help: l.setFileQuotaHelp),
      'DISK_RESERVE_MB' => (title: l.setDiskReserve, help: l.setDiskReserveHelp),
      'STUN' => (title: l.setStun, help: l.setStunHelp),
      'ADMINS' => (title: l.setAdmins, help: l.setAdminsHelp),
      'TELEGRAM_TOKEN' => (title: l.setTelegramToken, help: l.setTelegramTokenHelp),
      'TELEGRAM_PROXY' => (title: l.setTelegramProxy, help: l.setTelegramProxyHelp),
      'TELEGRAM_SHARE' => (title: l.setTelegramShare, help: l.setTelegramShareHelp),
      'SEEDS' => (title: l.setSeeds, help: l.setSeedsHelp),
      'FEDERATION' => (title: l.setFederation, help: l.setFederationHelp),
      'FEDERATION_DENY' => (title: l.setFederationDeny, help: l.setFederationDenyHelp),
      'FEDERATION_ALLOW' => (title: l.setFederationAllow, help: l.setFederationAllowHelp),
      'TRUSTED' => (title: l.setTrusted, help: l.setTrustedHelp),
      'FEDERATION_PEERS' => (title: l.setFederationPeers, help: l.setFederationPeersHelp),
      'MIRRORS' => (title: l.setMirrors, help: l.setMirrorsHelp),
      'RELAY' => (title: l.setRelay, help: l.setRelayHelp),
      'RELAY_DOMAIN' => (title: l.setRelayDomain, help: l.setRelayDomainHelp),
      'RELAY_MAX' => (title: l.setRelayMax, help: l.setRelayMaxHelp),
      'REPORTS_TO' => (title: l.setReportsTo, help: l.setReportsToHelp),
      'CALL_MBIT' => (title: l.setCallMbit, help: l.setCallMbitHelp),
      'EXTENSIONS' => (title: l.setExtensions, help: l.setExtensionsHelp),
      'DIRECTORY' => (title: l.setDirectory, help: l.setDirectoryHelp),
      _ => (title: key, help: help),
    };

/// Name of a choice (registration modes); others stay as they are.
String _choiceText(String value, L10n l) => switch (value) {
  'open' => l.serversRegOpen,
  'invite' => l.serversRegInvite,
  'closed' => l.serversRegClosed,
  _ => value,
};

/// A server setting: a switch, a list or a text field, depending on its kind.
/// The same one is used in the installer and in the administration panel.
class ServerSettingField extends StatefulWidget {
  const ServerSettingField({
    super.key,
    required this.name,
    required this.help,
    required this.kind,
    required this.value,
    required this.onChanged,
    this.choices = const [],
    this.secretSet = false,
    this.enabled = true,
  });

  final String name;
  final String help;
  final ServerSettingKind kind;
  final String value;
  final List<String> choices;

  /// A secret is already set (its value is never shown).
  final bool secretSet;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  State<ServerSettingField> createState() => _ServerSettingFieldState();
}

class _ServerSettingFieldState extends State<ServerSettingField> {
  late final _text = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(ServerSettingField old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value && widget.value != _text.text) _text.text = widget.value;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final w = widget;
    final text = serverSettingText(w.name, w.help, l);
    switch (w.kind) {
      case ServerSettingKind.switch_:
        return AppSettingRow(
          title: text.title,
          description: text.help,
          control: AppSwitch(
            value: w.value == 'on',
            onChanged: w.enabled ? (v) => w.onChanged(v ? 'on' : 'off') : null,
          ),
        );
      case ServerSettingKind.choice:
        return AppSettingRow(
          title: text.title,
          description: text.help,
          control: SizedBox(
            width: 190,
            child: AppSelect<String>(
              value: w.value,
              options: [for (final c in w.choices) (c, _choiceText(c, l))],
              onChanged: w.enabled ? w.onChanged : null,
            ),
          ),
        );
      case ServerSettingKind.text || ServerSettingKind.number || ServerSettingKind.list || ServerSettingKind.secret:
        final secret = w.kind == ServerSettingKind.secret;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: AppTextField(
            controller: _text,
            label: text.title,
            helper: text.help,
            hint: secret && w.secretSet ? l.adminSecretSet : null,
            password: secret,
            enabled: w.enabled,
            keyboardType: w.kind == ServerSettingKind.number ? TextInputType.number : null,
            onChanged: w.onChanged,
          ),
        );
    }
  }
}
