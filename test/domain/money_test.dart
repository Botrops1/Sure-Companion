import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/money.dart';

// Non-breaking space, as intl puts it between the number and the euro sign.
const nbsp = '\u00A0';

void main() {
  group('MoneyFormat', () {
    test('German format: 1.234,56 €', () {
      final f = MoneyFormat('de');
      expect(f.format(const Money(123456, 'EUR')), '1.234,56$nbsp€');
      expect(f.format(const Money(1250, 'EUR')), '12,50$nbsp€');
      expect(f.format(const Money(0, 'EUR')), '0,00$nbsp€');
      expect(f.format(const Money(7, 'EUR')), '0,07$nbsp€');
    });

    test('English format: €12.50', () {
      final f = MoneyFormat('en');
      expect(f.format(const Money(1250, 'EUR')), '€12.50');
      expect(f.format(const Money(123456, 'EUR')), '€1,234.56');
    });

    test('negative balances keep their sign', () {
      expect(
        MoneyFormat('de').format(const Money(-2350, 'EUR')),
        '-23,50$nbsp€',
      );
    });

    test('uses the currency of the amount, not of the family', () {
      expect(
        MoneyFormat('de').format(const Money(1000, 'USD')),
        '10,00$nbsp\$',
      );
    });

    test('currencies with 0 or 3 decimals use their own minor unit', () {
      // JPY has no minor unit: 1234 cents = 1234 yen. KWD has 3 decimals.
      expect(
        MoneyFormat('en').format(const Money(1234, 'JPY')).replaceAll('¥', ''),
        '1,234',
      );
      expect(
        MoneyFormat('en')
            .format(const Money(1234, 'KWD'))
            .replaceAll(RegExp('[^0-9.,]'), ''),
        '1.234',
      );
    });

    test('formats every cent value exactly (no floating point drift)', () {
      final f = MoneyFormat('en');
      // Whole range of cents for a few magnitudes, compared with integer maths.
      for (final base in [0, 99, 100000, 99999999, 123456789012]) {
        for (var cents = base; cents < base + 1000; cents++) {
          final expectedFraction = (cents % 100).toString().padLeft(2, '0');
          final text = f.format(Money(cents, 'USD'));
          expect(
            text.substring(text.length - 2),
            expectedFraction,
            reason: 'cents=$cents',
          );
        }
      }
    });

    test('unknown or missing locale falls back to English', () {
      expect(MoneyFormat(null).locale, 'en');
      expect(MoneyFormat('').locale, 'en');
      expect(MoneyFormat('xx-YY-nonsense').locale, 'en');
      expect(MoneyFormat('pt-BR').locale, 'pt_BR');
      expect(MoneyFormat('de-AT').locale, anyOf('de_AT', 'de'));
    });
  });

  group('Money', () {
    test('adds amounts of the same currency', () {
      expect(
        const Money(150, 'EUR') + const Money(250, 'EUR'),
        const Money(400, 'EUR'),
      );
    });

    test('refuses to add different currencies', () {
      expect(
        () => const Money(1, 'EUR') + const Money(1, 'USD'),
        throwsArgumentError,
      );
    });

    test('toString does not reveal the amount', () {
      expect(const Money(123456, 'EUR').toString(), isNot(contains('1234')));
    });
  });
}
