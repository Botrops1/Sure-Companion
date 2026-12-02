// Issue #88: the month title and the day headers of the history.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/ui/time_text.dart';

void main() {
  test('month titles', () {
    expect(
      monthRangeTitle(const DatePeriod('2026-11-01', '2026-11-30')),
      'November 2026',
    );
    expect(
      monthRangeTitle(const DatePeriod('2026-09-01', '2026-11-30')),
      'September – November 2026',
    );
    expect(
      monthRangeTitle(const DatePeriod('2025-12-01', '2026-01-31')),
      'December 2025 – January 2026',
    );
  });

  group('day headers', () {
    final today = DateTime(2026, 11, 13);
    String header(DateTime day, String format) => dayHeader(
      day,
      today,
      dateFormat: format,
      todayText: 'Today',
      yesterdayText: 'Yesterday',
    );

    test('today, yesterday, then weekday and date without the year', () {
      expect(header(DateTime(2026, 11, 13), '%d.%m.%Y'), 'Today');
      expect(header(DateTime(2026, 11, 12), '%d.%m.%Y'), 'Yesterday');
      expect(header(DateTime(2026, 11, 2), '%d.%m.%Y'), 'Mon 02.11.');
    });

    test('other date formats lose their year the same way', () {
      expect(header(DateTime(2026, 11, 2), '%m/%d/%Y'), 'Mon 11/02');
      expect(header(DateTime(2026, 11, 2), '%Y-%m-%d'), 'Mon 11-02');
    });

    test('a day of another year keeps its year', () {
      expect(header(DateTime(2025, 12, 31), '%d.%m.%Y'), 'Wed 31.12.2025');
    });

    test('yesterday across a month and a year', () {
      expect(
        dayHeader(
          DateTime(2025, 12, 31),
          DateTime(2026, 1, 1),
          dateFormat: '%d.%m.%Y',
          todayText: 'Today',
          yesterdayText: 'Yesterday',
        ),
        'Yesterday',
      );
    });
  });
}
