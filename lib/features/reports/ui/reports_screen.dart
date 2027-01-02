import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../core/errors.dart';
import '../../../core/format.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../../ui/theme/tokens.dart';
import '../../chats/ui/saved_toast.dart';
import '../../contacts/ui/contact_actions.dart';
import '../../contacts/ui/person_avatar.dart';
import '../state/reports_state.dart';

/// Reports I have got: the list on the left, the chosen one on the right.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  /// `null`: all kinds.
  ReportKind? _filter;

  /// `null`: in any state.
  ReportState? _only;
  String? _open;
  final _picked = <String>{};
  var _exporting = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(reportsProvider, (_, now) {
      if (now case AsyncData(isLoading: false, value: final items)) ref.read(reportsControllerProvider).seen(items);
    }, fireImmediately: true);
  }

  Future<void> _export(List<ReportItem> items) async {
    if (_exporting || items.isEmpty) return;
    setState(() => _exporting = true);
    try {
      final path = await ref.read(reportsControllerProvider).export(items);
      if (mounted) showSavedToast(context, path);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _pickState(List<ReportItem> items, Rect at) async {
    final l = L10n.of(context);
    final state = await showAppMenuUnder<ReportState>(context, at, minWidth: 200, [
      for (final s in ReportState.values)
        AppMenuItem(s, _stateName(l, s), dot: _stateColor(context, s), selected: items.every((r) => r.state == s)),
    ]);
    if (state == null || !mounted) return;
    await _do((c) => c.setState(items, state));
    if (mounted) setState(_picked.clear);
  }

  Future<void> _write(ReportItem r) async {
    final navigation = ref.read(navigationProvider.notifier);
    final tab = ref.read(sidebarTabProvider);
    await writeToPerson(context, ref, r.sender, r.senderName);
    if (mounted && ref.read(selectedRoomProvider) != null) navigation.open(tab);
  }

  Future<void> _delete(ReportItem r) async {
    final l = L10n.of(context);
    final ok = await showAppDialog<bool>(
      context,
      title: l.reportDeleteTitle,
      content: (_) => AppText(l.reportDeleteText),
      actions: (ctx) => [
        AppButton(label: l.commonCancel, variant: AppButtonVariant.ghost, onPressed: () => Navigator.of(ctx).pop()),
        AppButton(
          label: l.reportDelete,
          variant: AppButtonVariant.danger,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    );
    if (ok != true || !mounted) return;
    await _do((c) => c.delete(r));
    if (mounted) setState(() => _open = null);
  }

  Future<void> _do(Future<void> Function(ReportsController c) action) async {
    try {
      await action(ref.read(reportsControllerProvider));
      ref.invalidate(reportsProvider);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final state = ref.watch(reportsProvider);
    final all = state.value ?? const <ReportItem>[];
    final kind = [
      for (final r in all)
        if (_filter == null || r.report.kind == _filter) r,
    ];
    // By the state, and the newest first in each.
    final shown = [
      for (final s in ReportState.values)
        if (_only == null || _only == s)
          for (final r in kind)
            if (r.state == s) r,
    ];
    final picked = [
      for (final r in shown)
        if (_picked.contains(r.id)) r,
    ];
    final open = all.where((r) => r.id == _open).firstOrNull;
    return AppSplitPanel(
      title: l.reportsTitle,
      onBack: () => setState(() => _open = null),
      actions: [
        if (shown.isNotEmpty)
          AppButton(
            label: picked.isEmpty ? l.reportsExportAll : l.reportsExportPicked(picked.length),
            icon: AppIcons.download,
            variant: AppButtonVariant.secondary,
            busy: _exporting,
            onPressed: () => _export(picked.isEmpty ? shown : picked),
          ),
      ],
      list: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(context.tokens.space.m),
            child: AppSegmented<ReportKind?>(
              expand: true,
              segments: [
                AppSegment(null, l.reportsAll),
                AppSegment(ReportKind.bug, l.reportsBugs),
                AppSegment(ReportKind.idea, l.reportsIdeas),
              ],
              value: _filter,
              onChanged: (v) => setState(() => _filter = v),
            ),
          ),
          if (all.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(context.tokens.space.m, 0, context.tokens.space.m, context.tokens.space.s),
              child: Wrap(
                spacing: context.tokens.space.s,
                runSpacing: context.tokens.space.s,
                children: [
                  for (final s in [null, ...ReportState.values])
                    AppChip(
                      label: s == null ? l.reportsAnyState : _stateName(l, s),
                      dot: s == null ? null : _stateColor(context, s),
                      count: s == null ? kind.length : kind.where((r) => r.state == s).length,
                      selected: _only == s,
                      onTap: () => setState(() => _only = s),
                    ),
                ],
              ),
            ),
          if (shown.length > 1)
            Row(
              children: [
                Expanded(
                  child: AppCheckbox(
                    value: picked.length == shown.length,
                    label: picked.isEmpty ? l.reportsPickAll(shown.length) : l.reportsPicked(picked.length),
                    onChanged: (on) => setState(() {
                      _picked.clear();
                      if (on) _picked.addAll(shown.map((r) => r.id));
                    }),
                  ),
                ),
                if (picked.isNotEmpty) ...[
                  Builder(
                    builder: (context) => AppButton(
                      label: l.reportsState,
                      onPressed: () {
                        final box = context.findRenderObject()! as RenderBox;
                        _pickState(picked, box.localToGlobal(Offset.zero) & box.size);
                      },
                    ),
                  ),
                  const AppGap.m(),
                ],
              ],
            ),
          Expanded(
            child: switch (state) {
              AsyncValue(hasValue: false, :final error?) => Padding(
                padding: EdgeInsets.all(context.tokens.space.m),
                child: AppStatus(tone: AppStatusTone.danger, text: describeError(error, l)),
              ),
              AsyncValue(hasValue: false) => const Center(child: AppSpinner()),
              _ when shown.isEmpty => Center(child: AppText.muted(l.reportsEmpty)),
              _ => ListView.builder(
                itemCount: shown.length,
                itemBuilder: (_, i) => _row(l, shown[i], open?.id == shown[i].id),
              ),
            },
          ),
        ],
      ),
      chosen: open == null ? null : _details(l, open),
    );
  }

  Widget _row(L10n l, ReportItem r, bool selected) => AppListTile(
    dense: true,
    selected: selected,
    leading: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppCheck(
          value: _picked.contains(r.id),
          tooltip: l.reportsPick,
          onChanged: (on) => setState(() => on ? _picked.add(r.id) : _picked.remove(r.id)),
        ),
        _KindIcon(r.report.kind),
      ],
    ),
    title: r.senderName,
    subtitle: r.report.text,
    beside: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: context.tokens.space.s,
      children: [
        Flexible(child: AppStateLabel(_stateName(l, r.state), color: _stateColor(context, r.state))),
        AppText.caption(formatShortDate(r.ts.toInt(), l)),
      ],
    ),
    onTap: () => setState(() => _open = r.id),
  );

  Widget _details(L10n l, ReportItem r) {
    final info = [
      formatWhen(r.ts.toInt(), l),
      if (r.report.version.isNotEmpty) 'Koksha ${r.report.version}',
      if (r.report.system.isNotEmpty) r.report.system,
    ].join(' · ');
    final minutes = r.report.minutes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppListTile(
          leading: PersonAvatar(address: r.sender, name: r.senderName),
          title: r.senderName,
          subtitle: info,
        ),
        const AppGap.s(),
        AppButtons(
          children: [
            AppStateButton(
              color: _stateColor(context, r.state),
              label: _stateName(l, r.state),
              tinted: true,
              onTap: (at) => _pickState([r], at),
            ),
            AppButton(
              label: l.reportExport,
              icon: AppIcons.download,
              variant: AppButtonVariant.secondary,
              onPressed: () => _export([r]),
            ),
            AppButton(
              label: l.reportWrite,
              icon: AppIcons.chat,
              variant: AppButtonVariant.secondary,
              onPressed: () => _write(r),
            ),
          ],
        ),
        const AppGap.m(),
        Flexible(
          flex: r.journal == null ? 1 : 0,
          fit: r.journal == null ? FlexFit.tight : FlexFit.loose,
          child: SingleChildScrollView(child: AppText(r.report.text)),
        ),
        if (r.journal != null) ...[
          const AppGap.m(),
          AppText.section(minutes == null ? l.reportJournal : l.reportJournalFor(minutes)),
          const AppGap.s(),
          Expanded(
            child: switch (ref.watch(reportJournalProvider(r.id))) {
              AsyncValue(value: final text?) => AppJournal(text),
              AsyncError(:final error) => Align(
                alignment: Alignment.topLeft,
                child: AppStatus(tone: AppStatusTone.danger, text: describeError(error, l)),
              ),
              _ => const Center(child: AppSpinner()),
            },
          ),
        ],
        const AppGap.m(),
        AppButtons(
          children: [
            AppButton(
              label: l.reportDelete,
              icon: AppIcons.delete,
              variant: AppButtonVariant.danger,
              onPressed: () => _delete(r),
            ),
          ],
        ),
      ],
    );
  }
}

String _stateName(L10n l, ReportState s) => switch (s) {
  ReportState.waiting => l.reportWaiting,
  ReportState.working => l.reportWorking,
  ReportState.checking => l.reportChecking,
  ReportState.postponed => l.reportPostponed,
  ReportState.solved => l.reportSolved,
};

Color _stateColor(BuildContext context, ReportState s) {
  final c = context.tokens.colors;
  return switch (s) {
    ReportState.waiting => c.warning,
    ReportState.working => c.accent,
    ReportState.checking => c.checking,
    ReportState.postponed => c.textMuted,
    ReportState.solved => c.success,
  };
}

class _KindIcon extends StatelessWidget {
  const _KindIcon(this.kind);

  final ReportKind kind;

  @override
  Widget build(BuildContext context) => switch (kind) {
    ReportKind.bug => const AppIcon(AppIcons.bug, tone: AppIconTone.danger),
    ReportKind.idea => const AppIcon(AppIcons.idea, tone: AppIconTone.warning),
  };
}
