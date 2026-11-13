import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/amount_input.dart';
import 'package:sure_companion/domain/money.dart';

int? cents(String text, [String currency = 'EUR']) =>
    parseAmount(text, currency).cents;
AmountProblem? problem(String text, [String currency = 'EUR']) =>
    parseAmount(text, currency).problem;

void main() {
  group('parseAmount', () {
    test('comma and dot both work', () {
      expect(cents('12,50'), 1250);
      expect(cents('12.50'), 1250);
      expect(cents('12,5'), 1250);
      expect(cents('12'), 1200);
      expect(cents('0,07'), 7);
      expect(cents(',5'), 50);
      expect(cents('12,'), 1200);
      expect(cents('  12,50  '), 1250);
    });

    test(
      'never goes through a double (0.1 + 0.2 style amounts stay exact)',
      () {
        expect(cents('0,29'), 29);
        expect(cents('1234567,89'), 123456789);
        expect(cents('9999999999,99'), 999999999999);
      },
    );

    test('leading zeros are ignored', () {
      expect(cents('0012,50'), 1250);
    });

    test('zero is not an amount', () {
      expect(problem('0'), AmountProblem.zero);
      expect(problem('0,00'), AmountProblem.zero);
      expect(problem('000'), AmountProblem.zero);
    });

    test('empty and nonsense are refused', () {
      expect(problem(''), AmountProblem.empty);
      expect(problem('   '), AmountProblem.empty);
      expect(problem('abc'), AmountProblem.notANumber);
      expect(problem(','), AmountProblem.notANumber);
      expect(problem('.'), AmountProblem.notANumber);
      expect(problem('-5'), AmountProblem.notANumber);
      expect(problem('+5'), AmountProblem.notANumber);
      expect(problem('1e3'), AmountProblem.notANumber);
      expect(problem('12 50'), AmountProblem.notANumber);
    });

    test('thousands separators are refused instead of guessed', () {
      expect(problem('1.234,56'), AmountProblem.notANumber);
      expect(problem('1,234.56'), AmountProblem.notANumber);
      expect(problem('1,2,3'), AmountProblem.notANumber);
    });

    test('more decimals than the currency has are refused', () {
      expect(problem('12,505'), AmountProblem.tooManyDecimals);
      expect(problem('12,5', 'JPY'), AmountProblem.tooManyDecimals);
      expect(cents('1250', 'JPY'), 1250);
      expect(cents('1,234', 'KWD'), 1234);
    });

    test('more than 10 digits is too big', () {
      expect(problem('12345678901'), AmountProblem.tooBig);
    });
  });

  group('Money.toDecimalString', () {
    test('two-decimal currencies', () {
      expect(const Money(1250, 'EUR').toDecimalString(), '12.50');
      expect(const Money(5, 'EUR').toDecimalString(), '0.05');
      expect(const Money(100, 'EUR').toDecimalString(), '1.00');
      expect(const Money(123456789, 'USD').toDecimalString(), '1234567.89');
    });

    test('currencies with 0 and 3 decimals', () {
      expect(const Money(1250, 'JPY').toDecimalString(), '1250');
      expect(const Money(1234, 'KWD').toDecimalString(), '1.234');
      expect(const Money(7, 'KWD').toDecimalString(), '0.007');
    });

    test('a negative amount is a programming error', () {
      expect(
        () => const Money(-1, 'EUR').toDecimalString(),
        throwsArgumentError,
      );
    });

    test('round trip with parseAmount', () {
      for (final c in [1, 9, 10, 99, 100, 1250, 99999999999]) {
        final text = Money(c, 'EUR').toDecimalString();
        expect(cents(text), c);
      }
    });
  });
}
