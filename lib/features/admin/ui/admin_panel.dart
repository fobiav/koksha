import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../reports/ui/received_reports_row.dart';
import '../../servers/ui/server_setting_field.dart';
import '../state/admin_state.dart';
import 'server_load_view.dart';

enum _Tab { overview, settings, users, servers }

/// "Server" in settings: everything its administrator needs day to day,
/// without a terminal. Shown only to administrators.
class AdminPanel extends ConsumerStatefulWidget {
  const AdminPanel({super.key});

  @override
  ConsumerState<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends ConsumerState<AdminPanel> {
  var _tab = _Tab.overview;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTabs<_Tab>(
          value: _tab,
          onChanged: (t) => setState(() => _tab = t),
          tabs: [
            AppTab(_Tab.overview, l.adminOverview),
            AppTab(_Tab.settings, l.adminSettings),
            AppTab(_Tab.users, l.adminUsers),
            AppTab(_Tab.servers, l.adminServers),
          ],
        ),
        const AppGap.m(),
        switch (_tab) {
          _Tab.overview => const ServerLoadView(),
          _Tab.settings => const _Settings(),
          _Tab.users => const _Users(),
          _Tab.servers => const _Servers(),
        },
      ],
    );
  }
}

/// What came from the server, a spinner or an error.
class _Loaded<T> extends StatelessWidget {
  const _Loaded({required this.value, required this.builder});

  final AsyncValue<T?> value;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => switch (value) {
    AsyncValue(value: final data?) => builder(data),
    AsyncError(:final error) => AppStatus(tone: AppStatusTone.danger, text: describeError(error, L10n.of(context))),
    _ => const Center(child: AppSpinner()),
  };
}

class _Settings extends ConsumerStatefulWidget {
  const _Settings();

  @override
  ConsumerState<_Settings> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<_Settings> {
  /// Edited and not yet saved.
  final _changes = <String, String>{};
  var _saving = false;

  Future<void> _save() async {
    final l = L10n.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(adminControllerProvider).save(_changes);
      if (!mounted) return;
      _changes.clear();
      showAppToast(context, l.adminSaved, tone: AppStatusTone.success);
    } catch (e) {
      if (!mounted) return;
      // The server names the setting that did not fit.
      final reason = e is CoreError && e.apiCode == ErrorCode.badRequest ? e.message : null;
      if (reason == null) {
        showError(context, e);
      } else {
        showAppToast(context, l.adminRejected(reason), tone: AppStatusTone.danger);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return _Loaded(
      value: ref.watch(adminSettingsProvider),
      builder: (settings) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.muted(l.adminSettingsHint),
          const AppGap.s(),
          for (final s in settings) ...[
            ServerSettingField(
              key: ValueKey(s.key),
              name: s.key,
              help: s.help,
              kind: s.kind,
              choices: s.choices,
              value: _changes[s.key] ?? s.value,
              secretSet: s.set_,
              enabled: !_saving,
              onChanged: (v) => setState(() {
                // An empty secret field means "keep the current one".
                if (v == s.value) {
                  _changes.remove(s.key);
                } else {
                  _changes[s.key] = v;
                }
              }),
            ),
            if (s.key == reportsToKey) const ReceivedReportsRow(),
          ],
          const AppGap.m(),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              label: l.adminSave,
              variant: AppButtonVariant.primary,
              busy: _saving,
              onPressed: _changes.isEmpty ? null : _save,
            ),
          ),
        ],
      ),
    );
  }
}

class _Users extends ConsumerStatefulWidget {
  const _Users();

  @override
  ConsumerState<_Users> createState() => _UsersState();
}

class _UsersState extends ConsumerState<_Users> {
  var _query = '';

  Future<void> _change(ServerUserItem u, {bool? admin, bool? disabled, bool? canInvite}) async {
    final l = L10n.of(context);
    if (disabled == true) {
      final ok = await showAppDialog<bool>(
        context,
        title: l.adminBlockTitle(u.username),
        content: (_) => AppText(l.adminBlockText),
        actions: (ctx) => [
          AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
          AppButton(
            label: l.adminBlock,
            variant: AppButtonVariant.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      );
      if (ok != true) return;
    }
    try {
      await ref
          .read(adminControllerProvider)
          .setUser(u.username, admin: admin, disabled: disabled, canInvite: canInvite);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _menu(ServerUserItem u, Offset at) async {
    final l = L10n.of(context);
    final v = await showAppMenu<String>(context, at, [
      AppMenuItem('admin', u.admin ? l.adminRemoveRights : l.adminGiveRights, icon: AppIcons.key),
      // An administrator invites anyway.
      if (!u.admin)
        AppMenuItem('invite', u.canInvite ? l.memberDenyInvite : l.memberAllowInvite, icon: AppIcons.personAdd),
      AppMenuItem(
        'block',
        u.disabled ? l.adminUnblock : l.adminBlock,
        icon: u.disabled ? AppIcons.check : AppIcons.close,
        danger: !u.disabled,
      ),
    ]);
    if (!mounted) return;
    switch (v) {
      case 'admin':
        await _change(u, admin: !u.admin);
      case 'invite':
        await _change(u, canInvite: !u.canInvite);
      case 'block':
        await _change(u, disabled: !u.disabled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final me = ref.watch(clientProvider)?.me().split('@').first;
    return _Loaded(
      value: ref.watch(adminUsersProvider),
      builder: (users) {
        final q = _query.trim().toLowerCase();
        final found = [
          for (final u in users)
            if (u.username.contains(q) || u.displayName.toLowerCase().contains(q)) u,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(hint: l.adminUserSearch, search: true, onChanged: (v) => setState(() => _query = v)),
            const AppGap.s(),
            for (final u in found)
              AppListTile(
                leading: AppAvatar(name: u.displayName, seed: u.username, size: 36),
                title: u.displayName == u.username ? u.username : '${u.displayName} (${u.username})',
                subtitle: [
                  if (u.disabled) l.adminBlocked else if (u.admin) l.adminIsAdmin,
                  l.adminRegistered(formatShortDate(u.createdAt.toInt(), l)),
                  if (u.lastSeen case final seen?) l.presenceLastSeen(formatLastSeen(seen.toInt(), l)),
                  formatSize(u.files.toInt(), l),
                ].join(' · '),
                onMenu: u.username == me ? null : (at) => _menu(u, at),
                trailing: u.username == me
                    ? null
                    : Builder(
                        builder: (ctx) => AppIconButton(
                          icon: AppIcons.more,
                          tooltip: l.serversMore,
                          onPressed: () {
                            final box = ctx.findRenderObject()! as RenderBox;
                            _menu(u, box.localToGlobal(box.size.center(Offset.zero)));
                          },
                        ),
                      ),
              ),
          ],
        );
      },
    );
  }
}

class _Servers extends ConsumerStatefulWidget {
  const _Servers();

  @override
  ConsumerState<_Servers> createState() => _ServersState();
}

class _ServersState extends ConsumerState<_Servers> {
  final _domain = TextEditingController();
  var _trustNew = false;
  var _busy = false;

  @override
  void dispose() {
    _domain.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final l = L10n.of(context);
    final domain = _domain.text.trim().toLowerCase();
    if (domain.isEmpty || _busy) return;
    final trusted = ref.read(trustedServersProvider);
    await _run(() async {
      await ref.read(adminControllerProvider).addServer(domain);
      if (_trustNew && trusted != null) {
        await ref.read(adminControllerProvider).trust(domain, true, trusted);
        _trustNew = false;
        _domain.clear();
        return l.adminServerTrustDone(domain);
      }
      _domain.clear();
      return l.adminServerAdded(domain);
    });
  }

  Future<void> _trust(String domain, bool on, List<String> now) async {
    final l = L10n.of(context);
    await _run(() async {
      await ref.read(adminControllerProvider).trust(domain, on, now);
      return on ? l.adminServerTrustDone(domain) : l.adminServerUntrustDone(domain);
    });
  }

  /// One change at a time; [change] returns what to say afterwards.
  Future<void> _run(Future<String> Function() change) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final done = await change();
      if (mounted) showAppToast(context, done, tone: AppStatusTone.success);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final trusted = ref.watch(trustedServersProvider);
    return _Loaded(
      value: ref.watch(adminServersProvider),
      builder: (known) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.muted(l.adminServersHint),
          const AppGap.s(),
          AppStatRow(l.adminBackedUp, '${known.backedUp}'),
          AppStatRow(l.adminMirrorsHere, '${known.mirrorsHere}'),
          const AppGap.m(),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _domain,
                  hint: l.adminServerDomain,
                  keyboardType: TextInputType.url,
                  onSubmitted: (_) => _add(),
                ),
              ),
              const AppGap.s(),
              AppButton(label: l.adminServerAdd, busy: _busy, onPressed: _add),
            ],
          ),
          if (trusted != null)
            AppCheckbox(
              value: _trustNew,
              label: l.adminServerTrustNew,
              onChanged: _busy ? null : (v) => setState(() => _trustNew = v),
            ),
          const AppGap.m(),
          if (known.servers.isEmpty) AppText.muted(l.adminServersEmpty),
          for (final s in known.servers)
            AppListTile(
              leading: const AppIcon(AppIcons.server),
              title: s.domain,
              subtitle: [
                if (s.trusted) l.adminServerTrusted,
                if (s.downSince case final since?)
                  l.adminServerDown(formatWhen(since.toInt(), l))
                else if (s.lastOkAt != null)
                  l.adminServerUp,
                if (s.open) l.adminServerOpen,
                if (s.mirrors) l.adminServerMirrors,
                if (s.telegram) l.adminServerTelegram,
              ].join(' · '),
              trailing: trusted == null
                  ? null
                  : AppIconButton(
                      icon: AppIcons.trust,
                      tooltip: s.trusted ? l.adminServerUntrust : l.adminServerTrust,
                      active: s.trusted,
                      onPressed: _busy ? null : () => _trust(s.domain, !s.trusted, trusted),
                    ),
            ),
        ],
      ),
    );
  }
}
