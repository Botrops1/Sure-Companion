import 'entry.dart' show isoDate;

/// A range of calendar dates, both ends included, as `yyyy-MM-dd` texts (which
/// compare correctly as plain text).
class DatePeriod {
  const DatePeriod(this.start, this.end);

  final String start;
  final String end;

  bool contains(String date) =>
      date.compareTo(start) >= 0 && date.compareTo(end) <= 0;

  @override
  bool operator ==(Object other) =>
      other is DatePeriod && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// The family's current "month" around [today] (plan 6.2 step 5, screen 7):
/// from the [monthStartDay] of this month, or of the month before if that day
/// has not come yet, to the day before the next [monthStartDay]. With the usual
/// start day 1 it is the calendar month. Sure only allows 1 to 28; anything
/// else is treated as 1.
DatePeriod currentPeriod(DateTime today, int monthStartDay) {
  final startDay = monthStartDay >= 1 && monthStartDay <= 28
      ? monthStartDay
      : 1;
  // `DateTime` carries months over (month 13 is January) and day 0 is the last
  // day of the month before, so no calendar table is needed.
  final start = today.day >= startDay
      ? DateTime(today.year, today.month, startDay)
      : DateTime(today.year, today.month - 1, startDay);
  final end = DateTime(start.year, start.month + 1, startDay - 1);
  return DatePeriod(isoDate(start), isoDate(end));
}
