import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../data/host_repository.dart';
import '../state/host_server.dart';

/// "Server on this computer": create, start, stop, invite people.
class HostCard extends ConsumerWidget {
  const HostCard({super.key, required this.onRegister});

  /// "Sign up on it": address and invite code.
  final void Function(String url, String invite) onRegister;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final t = context.tokens;
    final host = ref.watch(hostProvider);
    final st = host.value;
    final choice = st?.choice;
    final info = st?.info;
    final ctl = ref.read(hostProvider.notifier);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppIcon(AppIcons.monitor),
              const AppGap.s(),
              Expanded(child: AppText.title(choice?.name ?? l.hostTitle)),
              if (choice != null)
                AppStatus(
                  tone: info != null ? AppStatusTone.success : AppStatusTone.info,
                  text: info != null ? l.hostRunning : l.hostStopped,
                ),
            ],
          ),
          const AppGap.s(),
          if (choice == null) ...[
            AppText.muted(l.hostIntro),
            const AppGap.m(),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: l.hostCreate,
                icon: AppIcons.add,
                variant: AppButtonVariant.secondary,
                onPressed: host.isLoading ? null : () => _create(context, ref),
              ),
            ),
          ] else ...[
            AppText.muted(info != null ? l.hostLine(choice.domain, info.url) : l.hostDomain(choice.domain)),
            AppText.caption(choice.relay != null ? l.hostViaRelay(choice.relay!) : l.hostLocalOnly),
            if (info != null && info.relayed) _DirectLine(direct: info.direct),
            if (st?.error case final e?) ...[
              const AppGap.s(),
              AppStatus(tone: AppStatusTone.danger, text: describeError(e, l)),
            ],
            const AppGap.m(),
            Wrap(
              spacing: t.space.s,
              runSpacing: t.space.s,
              children: [
                if (info == null)
                  AppButton(
                    label: l.hostStart,
                    variant: AppButtonVariant.primary,
                    busy: st?.busy ?? false,
                    onPressed: ctl.start,
                  )
                else ...[
                  AppButton(
                    label: l.hostCopyLink,
                    icon: AppIcons.copy,
                    variant: AppButtonVariant.secondary,
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: info.inviteLink));
                      if (context.mounted) showAppToast(context, l.hostLinkCopied, tone: AppStatusTone.success);
                    },
                  ),
                  AppButton(
                    label: l.serversRegister,
                    icon: AppIcons.personAdd,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => onRegister(info.url, info.invite),
                  ),
                  AppButton(
                    label: l.hostStop,
                    variant: AppButtonVariant.ghost,
                    busy: st?.busy ?? false,
                    onPressed: ctl.stop,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) =>
      showAppDialog<void>(context, title: L10n.of(context).hostCreate, content: (_) => const _CreateForm());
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
  String? _error;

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
    if (!validDomain || (_port.text.trim().isNotEmpty && (port == null || port < 1024 || port > 65535))) {
      setState(() => _error = validDomain ? l.hostBadPort : l.hostBadDomain);
      return;
    }
    if (!local && _relay.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(hostProvider.notifier)
          .create(name: _name.text, domain: local ? domain : '', relay: local ? null : _relay.text.trim(), port: port);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = describeError(e, l);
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
          AppTextField(controller: _domain, label: l.hostDomainField, helper: l.hostDomainHelp),
        const AppGap.m(),
        AppTextField(
          controller: _port,
          label: l.hostPort,
          hint: '3000',
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _done(),
          error: _error,
        ),
        const AppGap.l(),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: context.tokens.space.s,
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
  const _DirectLine({required this.direct});

  final String? direct;

  @override
  ConsumerState<_DirectLine> createState() => _DirectLineState();
}

class _DirectLineState extends ConsumerState<_DirectLine> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => ref.read(hostProvider.notifier).refresh());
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
