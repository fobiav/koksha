import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../data/host_repository.dart';
import '../state/host_server.dart';

/// The servers on this computer: run, stop, sign up, delete.
class HostSection extends ConsumerWidget {
  const HostSection({super.key, required this.onRegister});

  /// "Sign up on it": address and invite code.
  final void Function(String url, String invite) onRegister;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final servers = ref.watch(hostProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.section(l.hostTitle),
        const AppGap.s(),
        if (servers.hasError) ...[
          AppStatus(tone: AppStatusTone.danger, text: describeError(servers.error!, l)),
          const AppGap.s(),
        ],
        for (final s in servers.value ?? const <HostServer>[]) ...[
          _HostCard(key: ValueKey(s.choice.folder), server: s, onRegister: onRegister),
          const AppGap.s(),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: l.hostCreate,
            icon: AppIcons.add,
            variant: AppButtonVariant.secondary,
            onPressed: servers.hasValue
                ? () => showAppDialog<void>(context, title: l.hostCreate, content: (_) => const _CreateForm())
                : null,
          ),
        ),
        const AppGap.s(),
        AppText.muted(l.hostIntro),
      ],
    );
  }
}

class _HostCard extends ConsumerWidget {
  const _HostCard({super.key, required this.server, required this.onRegister});

  final HostServer server;
  final void Function(String url, String invite) onRegister;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final HostServer(:choice, :info, :error, :busy, :portTaken) = server;
    final ctl = ref.read(hostProvider.notifier);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppAvatar.plain(AppIcons.monitor),
              const AppGap.m(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.heading(choice.name, maxLines: 1),
                    AppText.muted(
                      choice.relay != null ? l.hostLineRelay(choice.domain) : l.hostLineLocal(choice.domain),
                      maxLines: 1,
                    ),
                    if (info != null && !info.relayed) AppText.caption(info.url, maxLines: 1),
                  ],
                ),
              ),
              const AppGap.m(),
              AppStatus(
                tone: info != null
                    ? AppStatusTone.success
                    : error != null
                    ? AppStatusTone.danger
                    : AppStatusTone.info,
                text: info != null
                    ? l.hostRunning
                    : error != null
                    ? l.hostFailed
                    : l.hostStopped,
              ),
            ],
          ),
          if (info != null && info.relayed) ...[
            const AppGap.s(),
            _DirectLine(folder: choice.folder, direct: info.direct),
          ],
          if (error != null) ...[
            const AppGap.s(),
            AppStatus(
              tone: AppStatusTone.danger,
              text: portTaken ? l.hostPortTaken('${choice.port}') : describeError(error, l),
            ),
          ],
          const AppGap.m(),
          AppButtons(
            children: [
              if (info != null) ...[
                AppButton(
                  label: l.serversRegister,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => onRegister(info.url, info.invite),
                ),
                AppButton(
                  label: l.hostStop,
                  variant: AppButtonVariant.secondary,
                  busy: busy,
                  onPressed: () => ctl.stop(choice.folder),
                ),
              ] else
                AppButton(
                  label: portTaken ? l.hostTakeFreePort : l.hostStart,
                  variant: AppButtonVariant.primary,
                  busy: busy,
                  onPressed: () => ctl.start(choice.folder, anyPort: portTaken),
                ),
              AppButton(
                label: l.hostDelete,
                icon: AppIcons.delete,
                variant: AppButtonVariant.ghost,
                onPressed: busy ? null : () => _delete(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = L10n.of(context);
    final ok = await showAppDialog<bool>(
      context,
      title: l.hostDeleteTitle,
      content: (_) => AppText(l.hostDeleteText(server.choice.name)),
      actions: (ctx) => [
        AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
        AppButton(label: l.hostDelete, variant: AppButtonVariant.danger, onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    );
    if (ok == true) await ref.read(hostProvider.notifier).remove(server.choice.folder);
  }
}

enum _Access { relay, local }

class _CreateForm extends ConsumerStatefulWidget {
  const _CreateForm();

  @override
  ConsumerState<_CreateForm> createState() => _CreateFormState();
}

class _CreateFormState extends ConsumerState<_CreateForm> {
  final _name = TextEditingController();
  final _domain = TextEditingController(text: 'home.lan');
  late final _relay = TextEditingController(text: ref.read(hostRepositoryProvider).defaultRelay);
  final _port = TextEditingController();
  var _access = _Access.relay;
  var _busy = false;
  Object? _error;
  String? _badDomain;
  String? _badPort;

  @override
  void dispose() {
    for (final c in [_name, _domain, _relay, _port]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _done() async {
    final l = L10n.of(context);
    final domain = _domain.text.trim().toLowerCase();
    final port = _port.text.trim().isEmpty ? null : int.tryParse(_port.text.trim());
    final local = _access == _Access.local;
    final validDomain =
        !local || RegExp(r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$').hasMatch(domain);
    final validPort = _port.text.trim().isEmpty || (port != null && port >= 1024 && port <= 65535);
    setState(() {
      _error = null;
      _badDomain = validDomain ? null : l.hostBadDomain;
      _badPort = validPort ? null : l.hostBadPort;
    });
    if (!validDomain || !validPort || (!local && _relay.text.trim().isEmpty)) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(hostProvider.notifier)
          .create(name: _name.text, domain: local ? domain : '', relay: local ? null : _relay.text.trim(), port: port);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          if (e is CoreError && e.kind == CoreErrorKind.portTaken) {
            _badPort = describeError(e, l);
          } else {
            _error = e;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSegmented<_Access>(
          segments: [AppSegment(_Access.relay, l.hostAccessRelay), AppSegment(_Access.local, l.hostAccessLocal)],
          value: _access,
          onChanged: (a) => setState(() => _access = a),
        ),
        const AppGap.s(),
        AppText.muted(_access == _Access.relay ? l.hostRelayHelp : l.hostCreateHelp),
        const AppGap.m(),
        AppTextField(controller: _name, label: l.hostName, hint: l.hostNameHint, autofocus: true),
        const AppGap.m(),
        if (_access == _Access.relay)
          AppTextField(
            controller: _relay,
            label: l.hostRelay,
            helper: l.hostRelayFieldHelp,
            keyboardType: TextInputType.url,
          )
        else
          AppTextField(controller: _domain, label: l.hostDomainField, error: _badDomain),
        const AppGap.m(),
        AppTextField(
          controller: _port,
          label: l.hostPort,
          hint: l.hostPortHint,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _done(),
          error: _badPort,
        ),
        if (_error case final e?) ...[
          const AppGap.m(),
          AppStatus(tone: AppStatusTone.danger, text: describeError(e, l)),
        ],
        const AppGap.l(),
        AppButtons(
          end: true,
          children: [
            AppButton(
              label: l.commonCancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(label: l.hostCreateSubmit, variant: AppButtonVariant.primary, busy: _busy, onPressed: _done),
          ],
        ),
      ],
    );
  }
}

/// Whether there is direct access through the router. While the line is on
/// screen, the information is read again every 30 seconds.
class _DirectLine extends ConsumerStatefulWidget {
  const _DirectLine({required this.folder, required this.direct});

  final String folder;

  final String? direct;

  @override
  ConsumerState<_DirectLine> createState() => _DirectLineState();
}

class _DirectLineState extends ConsumerState<_DirectLine> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => ref.read(hostProvider.notifier).refresh(widget.folder));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final direct = widget.direct;
    return AppText.caption(direct != null ? l.hostDirectOn(direct) : l.hostDirectOff);
  }
}
