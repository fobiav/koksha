import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../data/deploy_repository.dart';
import '../state/deploy_job.dart';
import 'job_view.dart';
import 'server_setting_field.dart';
import 'ssh_fields.dart';

enum _Stage { connect, options, progress }

enum _Detail { simple, advanced }

/// The "Set up a server" wizard: login to the VPS → key check → settings →
/// progress.
class InstallWizard extends ConsumerStatefulWidget {
  const InstallWizard({super.key, required this.onClose, required this.onRegister});

  final VoidCallback onClose;
  final void Function(Installed installed) onRegister;

  @override
  ConsumerState<InstallWizard> createState() => _InstallWizardState();
}

class _InstallWizardState extends ConsumerState<InstallWizard> {
  final _ssh = SshFieldsController();
  var _stage = _Stage.connect;
  var _detail = _Detail.simple;
  String? _error;
  var _busy = false;

  /// Fingerprint of the VPS key: received but not confirmed / confirmed.
  String? _hostKey;
  var _keyConfirmed = false;

  // Installation settings.
  late InstallOptions _defaults;
  final _domain = TextEditingController();
  final _name = TextEditingController();
  final _appPort = TextEditingController();
  final _mem = TextEditingController();
  final _image = TextEditingController();
  final _binaryUrl = TextEditingController();
  var _registration = 'invite';
  var _mode = Mode.docker;
  var _caddy = true;
  var _voice = true;
  var _autoUpdate = true;
  late final List<ServerParam> _params;

  /// Settings changed from their defaults.
  final _settings = <String, String>{};

  @override
  void initState() {
    super.initState();
    _params = ref.read(deployRepositoryProvider).serverParams();
  }

  @override
  void dispose() {
    _ssh.dispose();
    for (final c in [_domain, _name, _appPort, _mem, _image, _binaryUrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _connect() async {
    final l = L10n.of(context);
    final e = _ssh.validate(l);
    if (e != null) return setState(() => _error = e);
    setState(() {
      _error = null;
      _busy = true;
      _hostKey = null;
      _keyConfirmed = false;
    });
    try {
      final key = await ref.read(deployRepositoryProvider).hostKey(_ssh.host.text.trim(), _ssh.portNumber!);
      if (mounted) setState(() => _hostKey = key);
    } catch (err) {
      if (mounted) setState(() => _error = describeError(err, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _confirmKey() {
    _defaults = ref.read(deployRepositoryProvider).simpleOptions(_ssh.host.text.trim());
    _domain.text = _defaults.domain;
    _name.text = _defaults.name;
    _appPort.text = '${_defaults.port}';
    _mem.text = _defaults.memLimit;
    _image.text = _defaults.image ?? '';
    _registration = _defaults.registration;
    _mode = _defaults.mode;
    _caddy = _defaults.caddy;
    _voice = _defaults.voice;
    _autoUpdate = _defaults.autoUpdate;
    setState(() {
      _keyConfirmed = true;
      _stage = _Stage.options;
    });
  }

  String? _opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  InstallOptions _options() {
    if (_detail == _Detail.simple) {
      return InstallOptions(
        domain: _domain.text.trim(),
        name: _defaults.name,
        registration: _defaults.registration,
        mode: _defaults.mode,
        caddy: _defaults.caddy,
        voice: _voice,
        port: _defaults.port,
        memLimit: _defaults.memLimit,
        autoUpdate: _autoUpdate,
        image: _defaults.image,
        settings: const [],
      );
    }
    return InstallOptions(
      domain: _domain.text.trim(),
      name: _opt(_name) ?? _defaults.name,
      registration: _registration,
      mode: _mode,
      caddy: _caddy,
      voice: _voice,
      port: int.tryParse(_appPort.text.trim()) ?? _defaults.port,
      memLimit: _opt(_mem) ?? _defaults.memLimit,
      autoUpdate: _autoUpdate,
      image: _mode == Mode.docker ? _opt(_image) : null,
      binaryUrl: _opt(_binaryUrl),
      settings: [
        for (final MapEntry(:key, :value) in _settings.entries)
          if (value.trim().isNotEmpty) (key, value.trim()),
      ],
    );
  }

  void _install() {
    final l = L10n.of(context);
    if (_domain.text.trim().isEmpty) return setState(() => _error = l.serversNeedDomain);
    final port = int.tryParse(_appPort.text.trim());
    if (_detail == _Detail.advanced && (port == null || port <= 0 || port > 65535)) {
      return setState(() => _error = l.serversBadPort);
    }
    if (ref.read(deployJobProvider)?.running ?? false) return setState(() => _error = l.serversRunning);
    setState(() {
      _error = null;
      _stage = _Stage.progress;
    });
    ref
        .read(deployJobProvider.notifier)
        .start(_ssh.login(hostKey: _hostKey), DeployAction.install, options: _options());
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AppScaffold(
      title: l.serversInstall,
      actions: [AppIconButton(icon: AppIcons.close, tooltip: l.serversClose, onPressed: widget.onClose)],
      body: switch (_stage) {
        _Stage.connect => _connectStage(l),
        _Stage.options => _optionsStage(l),
        _Stage.progress => _progressStage(l),
      },
    );
  }

  Widget _connectStage(L10n l) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText.muted(l.serversIntro),
      const AppGap.l(),
      SshFields(controller: _ssh, onSubmitted: _connect),
      if (_error != null) ...[const AppGap.m(), AppStatus(tone: AppStatusTone.danger, text: _error!)],
      const AppGap.l(),
      if (_hostKey case final key? when !_keyConfirmed) ...[
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText.heading(l.serversConfirmKeyTitle),
              const AppGap.s(),
              AppText(key),
              const AppGap.s(),
              AppText.muted(l.serversConfirmKeyText),
              const AppGap.m(),
              Row(
                children: [
                  AppButton(label: l.serversConfirmKey, variant: AppButtonVariant.primary, onPressed: _confirmKey),
                  const AppGap.s(),
                  AppButton(
                    label: l.commonCancel,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => setState(() => _hostKey = null),
                  ),
                ],
              ),
            ],
          ),
        ),
      ] else
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(label: l.serversNext, variant: AppButtonVariant.primary, busy: _busy, onPressed: _connect),
        ),
    ],
  );

  Widget _optionsStage(L10n l) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppSegmented<_Detail>(
        segments: [
          AppSegment(_Detail.simple, l.serversDetailSimple),
          AppSegment(_Detail.advanced, l.serversDetailAdvanced),
        ],
        value: _detail,
        onChanged: (d) => setState(() => _detail = d),
      ),
      const AppGap.l(),
      AppTextField(controller: _domain, label: l.serversDomain, helper: l.serversDomainHelper),
      const AppGap.m(),
      AppSettingRow(
        title: l.serversVoice,
        description: l.serversVoiceDescription,
        control: AppSwitch(value: _voice, onChanged: (v) => setState(() => _voice = v)),
      ),
      const AppGap.m(),
      AppSettingRow(
        title: l.serversAutoUpdate,
        description: l.serversAutoUpdateDescription,
        control: AppSwitch(value: _autoUpdate, onChanged: (v) => setState(() => _autoUpdate = v)),
      ),
      if (_detail == _Detail.advanced) ..._advanced(l),
      if (_error != null) ...[const AppGap.m(), AppStatus(tone: AppStatusTone.danger, text: _error!)],
      const AppGap.l(),
      Row(
        children: [
          AppButton(
            label: l.serversBack,
            variant: AppButtonVariant.ghost,
            onPressed: () => setState(() {
              _stage = _Stage.connect;
              _hostKey = null;
              _keyConfirmed = false;
            }),
          ),
          const Spacer(),
          AppButton(label: l.serversStart, variant: AppButtonVariant.primary, onPressed: _install),
        ],
      ),
    ],
  );

  List<Widget> _advanced(L10n l) => [
    const AppGap.l(),
    AppText.heading(l.serversGeneral),
    const AppGap.m(),
    AppTextField(controller: _name, label: l.serversName),
    const AppGap.m(),
    AppText.muted(l.serversRegistration),
    const AppGap.s(),
    AppSegmented<String>(
      segments: [
        AppSegment('invite', l.serversRegInvite),
        AppSegment('open', l.serversRegOpen),
        AppSegment('closed', l.serversRegClosed),
      ],
      value: _registration,
      onChanged: (v) => setState(() => _registration = v),
    ),
    const AppGap.m(),
    AppText.muted(l.serversRunMode),
    const AppGap.s(),
    AppSegmented<Mode>(
      segments: [AppSegment(Mode.docker, l.serversRunDocker), AppSegment(Mode.systemd, l.serversRunSystemd)],
      value: _mode,
      onChanged: (v) => setState(() => _mode = v),
    ),
    const AppGap.m(),
    AppSettingRow(
      title: l.serversCaddy,
      description: l.serversCaddyDescription,
      control: AppSwitch(value: _caddy, onChanged: (v) => setState(() => _caddy = v)),
    ),
    const AppGap.m(),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: AppTextField(controller: _appPort, label: l.serversAppPort, keyboardType: TextInputType.number),
        ),
        const AppGap.s(),
        Expanded(
          child: AppTextField(controller: _mem, label: l.serversMemLimit, enabled: _mode == Mode.docker),
        ),
      ],
    ),
    const AppGap.m(),
    if (_mode == Mode.docker) ...[
      AppTextField(controller: _image, label: l.serversImage, helper: l.serversImageHelper),
      const AppGap.m(),
    ],
    AppTextField(controller: _binaryUrl, label: l.serversBinaryUrl, helper: l.serversBinaryUrlHelper),
    const AppGap.l(),
    AppText.heading(l.serversSettings),
    const AppGap.s(),
    AppText.muted(l.serversSettingsHelper),
    for (final p in _params) ...[
      ServerSettingField(
        name: p.env,
        help: p.help,
        kind: p.kind,
        choices: p.choices,
        value: _settings[p.env] ?? p.defaultValue,
        onChanged: (v) => setState(() => _settings[p.env] = v),
      ),
    ],
  ];

  Widget _progressStage(L10n l) {
    final job = ref.watch(deployJobProvider);
    if (job == null) return const Center(child: AppSpinner());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JobView(job: job, onRegister: widget.onRegister),
        const AppGap.l(),
        Row(
          children: [
            if (job.status == DeployStatus.failed)
              AppButton(
                label: l.serversBack,
                variant: AppButtonVariant.ghost,
                onPressed: () {
                  ref.read(deployJobProvider.notifier).clear();
                  setState(() => _stage = _Stage.options);
                },
              ),
            const Spacer(),
            AppButton(
              label: job.running ? l.serversHide : l.serversClose,
              onPressed: () {
                if (!job.running) ref.read(deployJobProvider.notifier).clear();
                widget.onClose();
              },
            ),
          ],
        ),
        if (job.running) ...[const AppGap.s(), AppText.caption(l.serversHideHint)],
      ],
    );
  }
}
