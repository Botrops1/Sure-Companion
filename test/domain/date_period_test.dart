import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/date_period.dart';

void main() {
  group('currentPeriod (the family\'s "month")', () {
    test('start day 1 is the calendar month, also in February and in a leap '
        'year', () {
      expect(
        currentPeriod(DateTime(2026, 11, 13), 1),
        const DatePeriod('2026-11-01', '2026-11-30'),
      );
      expect(
        currentPeriod(DateTime(2026, 2, 28), 1),
        const DatePeriod('2026-02-01', '2026-02-28'),
      );
      expect(
        currentPeriod(DateTime(2028, 2, 10), 1),
        const DatePeriod('2028-02-01', '2028-02-29'),
      );
      expect(
        currentPeriod(DateTime(2026, 12, 31), 1),
        const DatePeriod('2026-12-01', '2026-12-31'),
      );
    });

    test('a later start day: before it the period began last month', () {
      // Salary on the 25th.
      expect(
        currentPeriod(DateTime(2026, 11, 13), 25),
        const DatePeriod('2026-10-25', '2026-11-24'),
      );
      expect(
        currentPeriod(DateTime(2026, 11, 25), 25),
        const DatePeriod('2026-11-25', '2026-12-24'),
      );
      expect(
        currentPeriod(DateTime(2026, 11, 24), 25),
        const DatePeriod('2026-10-25', '2026-11-24'),
      );
    });

    test('across the new year', () {
      expect(
        currentPeriod(DateTime(2027, 1, 5), 15),
        const DatePeriod('2026-12-15', '2027-01-14'),
      );
      expect(
        currentPeriod(DateTime(2026, 12, 20), 15),
        const DatePeriod('2026-12-15', '2027-01-14'),
      );
    });

    test('a start day outside 1 to 28 is treated as 1', () {
      for (final bad in [0, -3, 29, 31]) {
        expect(
          currentPeriod(DateTime(2026, 11, 13), bad),
          const DatePeriod('2026-11-01', '2026-11-30'),
          reason: '$bad',
        );
      }
    });

    test('contains() compares plain texts, both ends included', () {
      const period = DatePeriod('2026-11-01', '2026-11-30');
      expect(period.contains('2026-11-01'), isTrue);
      expect(period.contains('2026-11-30'), isTrue);
      expect(period.contains('2026-10-31'), isFalse);
      expect(period.contains('2026-12-01'), isFalse);
    });
  });

  group('parseIsoDate', () {
    test('reads a stored date and refuses what is not one', () {
      expect(parseIsoDate('2026-11-13'), DateTime(2026, 11, 13));
      expect(parseIsoDate('2026-02-30'), isNull, reason: 'not March 2');
      expect(parseIsoDate('2026-13-01'), isNull);
      expect(parseIsoDate('13.11.2026'), isNull);
      expect(parseIsoDate('2026-11-13T10:00:00Z'), isNull);
      expect(parseIsoDate(''), isNull);
    });
  });
}
