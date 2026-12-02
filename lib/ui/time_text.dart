import 'package:flutter/material.dart';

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
