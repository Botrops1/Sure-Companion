import 'money.dart';

/// Why typed text is not an amount.
enum AmountProblem {
  /// Nothing typed.
  empty,

  /// Letters, two separators, minus signs, thousands separators, ...
  notANumber,

  /// More decimals than the currency has (for example 12,505 euros).
  tooManyDecimals,

  /// Zero. An entry needs an amount above zero.
  zero,

  /// More than 10 digits before the separator.
  tooBig,
}

class AmountParse {
  const AmountParse.ok(int this.cents) : problem = null;
  const AmountParse.error(AmountProblem this.problem) : cents = null;

  /// In the currency's minor unit (cents), always above zero.
  final int? cents;
  final AmountProblem? problem;
}

/// Turns what the user typed into whole minor units, without ever using a
/// `double` (CLAUDE.md). Both `12,50` and `12.50` are accepted, whichever the
/// keyboard offers: one separator at most, so `1.234,56` is refused instead of
/// guessed.
AmountParse parseAmount(String text, String currency) {
  final typed = text.trim().replaceAll(' ', '');
  if (typed.isEmpty) return const AmountParse.error(AmountProblem.empty);
  if (!RegExp(r'^\d*[.,]?\d*$').hasMatch(typed) ||
      typed == '.' ||
      typed == ',') {
    return const AmountParse.error(AmountProblem.notANumber);
  }
  final split = typed.split(RegExp(r'[.,]'));
  final whole = split[0];
  final fraction = split.length > 1 ? split[1] : '';
  final digits = minorUnitDigits(currency);
  if (fraction.length > digits) {
    return const AmountParse.error(AmountProblem.tooManyDecimals);
  }
  // Leading zeros do not count ("0012" is 12).
  final wholeClean = whole.replaceFirst(RegExp(r'^0+'), '');
  if (wholeClean.length > 10) {
    return const AmountParse.error(AmountProblem.tooBig);
  }
  final cents = int.parse(
    '${wholeClean.isEmpty ? '0' : wholeClean}${fraction.padRight(digits, '0')}',
  );
  if (cents == 0) return const AmountParse.error(AmountProblem.zero);
  return AmountParse.ok(cents);
}
