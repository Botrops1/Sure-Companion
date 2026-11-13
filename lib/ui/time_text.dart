import 'package:flutter/material.dart';

/// "14:32" for today, "Nov 12, 2026 14:32" for another day. Follows the
/// phone's 12/24-hour setting.
String formatWhen(BuildContext context, DateTime when, {DateTime? now}) {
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
  return sameDay ? time : '${loc.formatShortDate(local)} $time';
}
