import 'package:material_ui/material_ui.dart';

/// Choosing a date, then time (the look comes from the theme, see
/// `buildThemeData`). `null` if cancelled.
Future<DateTime?> showAppDateTimePicker(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) async {
  final date = await showDatePicker(context: context, initialDate: initial, firstDate: first, lastDate: last);
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
    builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
