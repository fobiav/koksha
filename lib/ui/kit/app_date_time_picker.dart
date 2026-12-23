import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'app_dialog.dart';
import 'app_gap.dart';
import 'app_icon.dart';
import 'app_icon_button.dart';
import 'app_text_field.dart';

/// Choosing a date in a month grid and a time in a field, in one window.
/// `null` if cancelled. Days outside [first]…[last] cannot be chosen.
Future<DateTime?> showAppDateTimePicker(
  BuildContext context, {
  required String title,
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) => showAppDialog<DateTime>(
  context,
  title: title,
  width: 360,
  content: (_) => _DateTimePicker(initial: initial, first: first, last: last),
);

/// `9:05`, `09.05` or `905` as hours and minutes.
(int, int)? parseTimeOfDay(String text) {
  final m = RegExp(r'^(\d{1,2})\D?(\d{2})$').firstMatch(text.trim());
  if (m == null) return null;
  final (h, min) = (int.parse(m[1]!), int.parse(m[2]!));
  return h < 24 && min < 60 ? (h, min) : null;
}

class _DateTimePicker extends StatefulWidget {
  const _DateTimePicker({required this.initial, required this.first, required this.last});

  final DateTime initial;
  final DateTime first;
  final DateTime last;

  @override
  State<_DateTimePicker> createState() => _DateTimePickerState();
}

class _DateTimePickerState extends State<_DateTimePicker> {
  late var _day = DateUtils.dateOnly(widget.initial);
  late var _month = DateTime(widget.initial.year, widget.initial.month);
  late final _time = TextEditingController(text: '${_two(widget.initial.hour)}:${_two(widget.initial.minute)}');

  static String _two(int n) => '$n'.padLeft(2, '0');

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _submit() {
    final time = parseTimeOfDay(_time.text);
    if (time == null) return;
    Navigator.of(context).pop(DateTime(_day.year, _day.month, _day.day, time.$1, time.$2));
  }

  void _go(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = context.tokens;
    final names = MaterialLocalizations.of(context);
    final start = names.firstDayOfWeekIndex;
    final empty = (_month.weekday - start) % 7;
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final (first, last) = (DateUtils.dateOnly(widget.first), DateUtils.dateOnly(widget.last));
    final previous = _month.isAfter(first);
    final next = DateTime(_month.year, _month.month + 1).isBefore(last);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppIconButton(
              icon: AppIcons.prev,
              tooltip: names.previousMonthTooltip,
              onPressed: previous ? () => _go(-1) : null,
            ),
            Expanded(
              child: Text(names.formatMonthYear(_month), textAlign: TextAlign.center, style: t.text.label),
            ),
            AppIconButton(icon: AppIcons.next, tooltip: names.nextMonthTooltip, onPressed: next ? () => _go(1) : null),
          ],
        ),
        const AppGap.s(),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Text(
                  names.narrowWeekdays[(start + i) % 7],
                  textAlign: TextAlign.center,
                  style: t.text.caption.copyWith(color: t.colors.textMuted),
                ),
              ),
          ],
        ),
        const AppGap.xs(),
        // Always six rows, so the window does not jump between months.
        for (var row = 0; row < 6; row++)
          Row(
            children: [
              for (var i = row * 7 - empty + 1; i <= row * 7 - empty + 7; i++)
                Expanded(child: i < 1 || i > days ? const SizedBox(height: 36) : _cell(i, first, last)),
            ],
          ),
        const AppGap.m(),
        AppTextField(
          controller: _time,
          label: l.pickTime,
          error: parseTimeOfDay(_time.text) == null ? l.pickTimeWrong : null,
          autofocus: true,
          keyboardType: TextInputType.datetime,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        const AppGap.l(),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: t.space.s,
          runSpacing: t.space.s,
          children: [
            AppButton(
              label: l.commonCancel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(label: l.commonDone, variant: AppButtonVariant.primary, onPressed: _submit),
          ],
        ),
      ],
    );
  }

  Widget _cell(int number, DateTime first, DateTime last) {
    final day = DateTime(_month.year, _month.month, number);
    return _Day(
      day: day,
      selected: day == _day,
      today: DateUtils.isSameDay(day, DateTime.now()),
      onTap: day.isBefore(first) || day.isAfter(last) ? null : () => setState(() => _day = day),
    );
  }
}

class _Day extends StatefulWidget {
  const _Day({required this.day, required this.selected, required this.today, required this.onTap});

  final DateTime day;
  final bool selected;
  final bool today;
  final VoidCallback? onTap;

  @override
  State<_Day> createState() => _DayState();
}

class _DayState extends State<_Day> {
  var _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final on = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: on,
      selected: widget.selected,
      child: MouseRegion(
        cursor: on ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            height: 32,
            margin: const EdgeInsets.all(2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.selected ? c.accent : (_hover && on ? c.hover : null),
              borderRadius: BorderRadius.circular(t.radii.s),
              border: widget.today && !widget.selected ? Border.all(color: c.accent) : null,
            ),
            child: Text(
              '${widget.day.day}',
              style: t.text.body.copyWith(
                color: widget.selected ? c.onAccent : (on ? c.text : c.textMuted.withValues(alpha: 0.5)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
