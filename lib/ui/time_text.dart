import 'package:flutter/material.dart';

import '../domain/date_period.dart';
import '../domain/sure_date_format.dart';

/// "14:32" for today, "12.11.2026 14:32" for another day. The date is in the
/// family's date format [dateFormat], like every other date in the app (issue
/// #86, U1); the time follows the phone's 12/24-hour setting.
String formatWhen(
  BuildContext context,
  DateTime when, {
  required String dateFormat,
  DateTime? now,
}) {
  final local = when.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  final loc = MaterialLocalizations.of(context);
  final time = loc.formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  return sameDay ? time : '${formatSureDate(local, dateFormat)} $time';
}

/// Shorter than [formatWhen] for the quiet status line: the time for today,
/// only the date for another day.
String formatWhenShort(
  BuildContext context,
  DateTime when, {
  required String dateFormat,
  DateTime? now,
}) {
  final local = when.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  if (!sameDay) return formatSureDate(local, dateFormat);
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}

/// The months a history range covers, by name (issue #88): "November 2026",
/// "September – November 2026" or "December 2025 – January 2026". English,
/// like the rest of the app's text.
String monthRangeTitle(DatePeriod period) {
  final start = parseIsoDate(period.start);
  final end = parseIsoDate(period.end);
  if (start == null || end == null) return '${period.start} – ${period.end}';
  String monthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';
  if (start.year == end.year && start.month == end.month) {
    return monthYear(start);
  }
  if (start.year == end.year) {
    return '${_months[start.month - 1]} – ${monthYear(end)}';
  }
  return '${monthYear(start)} – ${monthYear(end)}';
}

/// The header of a day in the history (issue #88): "Today", "Yesterday",
/// then the short weekday and the date without the year ("Mon 16.11."), in
/// the family's date format. A day of another year keeps its year.
String dayHeader(
  DateTime day,
  DateTime today, {
  required String dateFormat,
  required String todayText,
  required String yesterdayText,
}) {
  final d = DateTime(day.year, day.month, day.day);
  final t = DateTime(today.year, today.month, today.day);
  if (d == t) return todayText;
  if (d == DateTime(t.year, t.month, t.day - 1)) return yesterdayText;
  final weekday = _weekdays[d.weekday - 1];
  final pattern = d.year == t.year ? _withoutYear(dateFormat) : dateFormat;
  return '$weekday ${formatSureDate(d, pattern)}';
}

/// [pattern] without its year and the separator next to it: "%d.%m.%Y" gives
/// "%d.%m.", "%m/%d/%Y" gives "%m/%d", "%Y-%m-%d" gives "%m-%d".
String _withoutYear(String pattern) {
  if (!pattern.contains('%Y')) return pattern;
  final trailing = RegExp(r'([/\- ])?%Y$');
  if (trailing.hasMatch(pattern)) {
    // "%d.%m.%Y" keeps the dot after the month, the German way.
    return pattern.replaceFirst(trailing, '');
  }
  return pattern.replaceFirst(RegExp(r'^%Y[/\-. ]?'), '');
}

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
