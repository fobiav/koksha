// Formatting of time and sizes for display, one place for the whole app.

import '../l10n/l10n.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// Message time: "14:05".
String formatTime(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${_two(d.hour)}:${_two(d.minute)}';
}

/// A short date in the order of the language: "21 Dec", "21.12", with the year
/// if it is not this one.
String formatDate(DateTime d, L10n l, {DateTime? now}) {
  final name = l.monthsShort.split(',')[d.month - 1];
  return d.year == (now ?? DateTime.now()).year
      ? l.dateShort(d.day, d.month, _two(d.day), _two(d.month), name)
      : l.dateShortYear(d.day, d.month, _two(d.day), _two(d.month), name, d.year);
}

/// Time in the chat list: today shows hours, earlier shows the date.
String formatShortDate(int ms, L10n l, {DateTime? now}) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final n = now ?? DateTime.now();
  if (d.year == n.year && d.month == n.month && d.day == n.day) return formatTime(ms);
  return formatDate(d, l, now: n);
}

/// When last online: "14:05", "yesterday at 14:05", "5 Dec at 14:05".
String formatLastSeen(int ms, L10n l, {DateTime? now}) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final day = DateTime(d.year, d.month, d.day);
  final time = formatTime(ms);
  if (day == today) return time;
  if (day == today.subtract(const Duration(days: 1))) return l.lastSeenYesterday(time);
  return l.lastSeenDate(formatShortDate(ms, l, now: n), time);
}

/// File size: "1.2 MB".
String formatSize(int bytes, L10n l) {
  if (bytes < 1024) return l.sizeBytes(bytes);
  final kb = bytes / 1024;
  if (kb < 1024) return l.sizeKb(kb.toStringAsFixed(kb < 10 ? 1 : 0).replaceAll('.', l.decimalPoint));
  final mb = kb / 1024;
  if (mb < 1024) return l.sizeMb(mb.toStringAsFixed(mb < 10 ? 1 : 0).replaceAll('.', l.decimalPoint));
  return l.sizeGb((mb / 1024).toStringAsFixed(1).replaceAll('.', l.decimalPoint));
}

/// Countdown: "0:09", "12:30", "1:02:03".
String formatCountdown(int ms) {
  final s = (ms / 1000).ceil().clamp(0, 1 << 31);
  final h = s ~/ 3600, m = s % 3600 ~/ 60, sec = s % 60;
  return h > 0 ? '$h:${_two(m)}:${_two(sec)}' : '$m:${_two(sec)}';
}

/// Lifetime of a disappearing message: "10 s", "5 min", "1 h", otherwise
/// "23:59:59".
String formatTtl(int seconds, L10n l) {
  if (seconds < 60) return l.durSeconds(seconds);
  if (seconds < 3600 && seconds % 60 == 0) return l.durMinutes(seconds ~/ 60);
  if (seconds % 3600 == 0) return l.durHours(seconds ~/ 3600);
  return formatCountdown(seconds * 1000);
}

/// When a scheduled message goes out: today "20:00", otherwise "21 Dec
/// at 09:00".
String formatWhen(int ms, L10n l, {DateTime? now}) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final n = now ?? DateTime.now();
  if (d.year == n.year && d.month == n.month && d.day == n.day) return formatTime(ms);
  return l.scheduleWhen(formatDate(d, l, now: n), formatTime(ms));
}

/// When something happened, in a sentence: "today at 17:24", otherwise "21 Dec at 09:00".
String formatHappened(int ms, L10n l, {DateTime? now}) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final n = now ?? DateTime.now();
  final today = d.year == n.year && d.month == n.month && d.day == n.day;
  return today ? l.whenToday(formatTime(ms)) : formatWhen(ms, l, now: n);
}

/// Birthday `MM-DD` for display: "17 April".
String formatBirthday(String mmdd, L10n l) {
  final m = int.tryParse(mmdd.substring(0, 2)) ?? 1;
  final d = int.tryParse(mmdd.substring(3)) ?? 1;
  final months = l.monthsGenitive.split(',');
  return l.birthdayDate(d, months[(m - 1).clamp(0, 11)]);
}

/// Whether the birthday is today (29 February counts as the 28th in ordinary
/// years).
bool isBirthdayToday(String? mmdd, {DateTime? now}) {
  if (mmdd == null || mmdd.length != 5) return false;
  final n = now ?? DateTime.now();
  final m = int.tryParse(mmdd.substring(0, 2));
  var d = int.tryParse(mmdd.substring(3));
  if (m == null || d == null) return false;
  final leap = n.year % 4 == 0 && (n.year % 100 != 0 || n.year % 400 == 0);
  if (m == 2 && d == 29 && !leap) d = 28;
  return n.month == m && n.day == d;
}

/// Input "DD.MM" (or "D.M") → `MM-DD`; `null` for a wrong date.
String? parseBirthdayInput(String input) {
  final m = RegExp(r'^\s*(\d{1,2})[.\-/ ](\d{1,2})\s*$').firstMatch(input);
  if (m == null) return null;
  final day = int.parse(m.group(1)!);
  final month = int.parse(m.group(2)!);
  const maxDay = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  if (month < 1 || month > 12 || day < 1 || day > maxDay[month - 1]) return null;
  return '${_two(month)}-${_two(day)}';
}

/// `MM-DD` → "DD.MM" for the input field.
String birthdayInputText(String mmdd) => '${mmdd.substring(3)}.${mmdd.substring(0, 2)}';

/// A day in the timeline: "Today", "Yesterday", "17 April", "17 April 2025".
String formatDay(int ms, L10n l, {DateTime? now}) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final n = now ?? DateTime.now();
  final days = DateTime.utc(n.year, n.month, n.day).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  if (days == 0) return l.dayToday;
  if (days == 1) return l.dayYesterday;
  final month = l.monthsGenitive.split(',')[d.month - 1];
  return d.year == n.year ? l.dayDate(d.day, month) : l.dayDateYear(d.day, month, d.year);
}

/// Whether it is the same day.
bool sameDay(int a, int b) {
  final x = DateTime.fromMillisecondsSinceEpoch(a);
  final y = DateTime.fromMillisecondsSinceEpoch(b);
  return x.year == y.year && x.month == y.month && x.day == y.day;
}
