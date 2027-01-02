import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/messaging/messaging.dart';
import '../../../l10n/l10n.dart';
import '../../../ui/kit/kit.dart';
import '../../chats/ui/saved_toast.dart';
import '../state/reports_state.dart';

/// Tell about an error or an idea: what will be sent is seen before sending.
Future<void> showReportDialog(BuildContext context) =>
    showAppDialog<void>(context, title: L10n.of(context).reportTitle, width: 520, content: (_) => const _ReportForm());

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm();

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  final _text = TextEditingController();
  var _kind = ReportKind.bug;
  var _minutes = 5;
  var _open = false;
  var _busy = false;
  var _sent = false;

  bool get _bug => _kind == ReportKind.bug;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(ReportsController ctl, Report report, String? journal) action) async {
    if (_busy || _text.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final ctl = ref.read(reportsControllerProvider);
      // The same that is shown in the window.
      final journal = _bug ? await ref.read(recentJournalProvider(_minutes).future) : null;
      await action(ctl, ctl.make(_kind, _text.text, _minutes), journal);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _send() => _run((ctl, report, journal) async {
    await ctl.send(report, journal);
    if (mounted) setState(() => _sent = true);
  });

  void _save() => _run((ctl, report, journal) async {
    final path = await ctl.save(report, journal);
    if (mounted) showSavedToast(context, path);
  });

  @override
  Widget build(BuildContext context) => _sent ? _done(context) : _form(context);

  Widget _form(BuildContext context) {
    final l = L10n.of(context);
    final to = ref.watch(reportsToProvider);
    final nobody = to.hasValue && to.value == null;
    final journal = ref.watch(recentJournalProvider(_minutes));
    final ready = !_busy && _text.text.trim().isNotEmpty && (!_bug || journal.hasValue);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSegmented<ReportKind>(
          expand: true,
          segments: [AppSegment(ReportKind.bug, l.reportBug), AppSegment(ReportKind.idea, l.reportIdea)],
          value: _kind,
          onChanged: (v) => setState(() => _kind = v),
        ),
        if (_bug) ...[
          const AppGap.m(),
          AppText.section(l.reportWhen),
          const AppGap.s(),
          AppSegmented<int>(
            expand: true,
            segments: [
              AppSegment(5, l.reportFiveMinutes),
              AppSegment(30, l.reportHalfHour),
              AppSegment(60, l.reportHour),
            ],
            value: _minutes,
            onChanged: (v) => setState(() => _minutes = v),
          ),
        ],
        const AppGap.m(),
        AppTextField(
          controller: _text,
          label: _bug ? l.reportWhatBug : l.reportWhatIdea,
          hint: _bug ? l.reportHintBug : l.reportHintIdea,
          autofocus: true,
          minLines: 4,
          maxLines: 8,
          maxLength: 4000,
          onChanged: (_) => setState(() {}),
        ),
        if (_bug) ...[
          const AppGap.m(),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: _open ? l.reportHide : l.reportShow,
              icon: _open ? AppIcons.collapse : AppIcons.chevronDown,
              variant: AppButtonVariant.ghost,
              onPressed: () => setState(() => _open = !_open),
            ),
          ),
          if (_open) ...[
            const AppGap.s(),
            SizedBox(
              height: 160,
              child: journal.hasValue ? AppJournal(journal.value!) : const Center(child: AppSpinner()),
            ),
          ],
        ],
        const AppGap.m(),
        AppText.muted(
          nobody
              ? l.reportNobody
              : _bug
              ? l.reportNoteBug
              : l.reportNoteIdea,
        ),
        const AppGap.l(),
        AppButtons(
          end: true,
          children: [
            AppButton(
              label: l.reportSave,
              icon: AppIcons.download,
              variant: nobody ? AppButtonVariant.primary : AppButtonVariant.ghost,
              onPressed: ready ? _save : null,
            ),
            if (!nobody)
              AppButton(
                label: l.reportSend,
                icon: AppIcons.send,
                busy: _busy,
                // Also while it is not known who gets it: sending asks again and says what is wrong.
                onPressed: ready ? _send : null,
              ),
          ],
        ),
      ],
    );
  }

  Widget _done(BuildContext context) {
    final l = L10n.of(context);
    return Column(
      children: [
        const AppGap.m(),
        const AppIcon(AppIcons.check, tone: AppIconTone.success, size: 48),
        const AppGap.m(),
        AppText.heading(l.reportSent),
        const AppGap.s(),
        AppText.muted(l.reportSentHint, align: TextAlign.center),
        const AppGap.l(),
        AppButtons(
          children: [
            AppButton(
              label: l.reportAgain,
              variant: AppButtonVariant.secondary,
              onPressed: () => setState(() {
                _text.clear();
                _open = false;
                _sent = false;
                // By now there is more in it.
                ref.invalidate(recentJournalProvider);
              }),
            ),
            AppButton(label: l.commonDone, onPressed: () => Navigator.of(context).pop()),
          ],
        ),
      ],
    );
  }
}
