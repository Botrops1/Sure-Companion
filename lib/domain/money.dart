import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// An amount of money: whole minor units (cents) plus a currency code.
///
/// Never a `double` (CLAUDE.md). The currency's minor unit is what Sure sends
/// as `*_cents`: 2 decimals for EUR and USD, 0 for JPY, 3 for KWD. Adding two
/// amounts of different currencies is a programming error and throws.
@immutable
class Money {
  const Money(this.cents, this.currency);

  final int cents;

  /// ISO code such as `EUR`.
  final String currency;

  Money operator +(Money other) {
    if (other.currency != currency) {
      throw ArgumentError('Cannot add different currencies');
    }
    return Money(cents + other.cents, currency);
  }

  /// The amount as plain decimal text with a dot, for example `12.50` (EUR),
  /// `1250` (JPY) or `1.234` (KWD). Built from the integer, never from a
  /// `double`. This is what the app sends to Sure. [cents] must not be
  /// negative (the app stores amounts positive, plan 5.2).
  String toDecimalString() {
    if (cents < 0) throw ArgumentError('Amounts are stored positive');
    final digits = minorUnitDigits(currency);
    if (digits == 0) return '$cents';
    final padded = cents.toString().padLeft(digits + 1, '0');
    final whole = padded.substring(0, padded.length - digits);
    return '$whole.${padded.substring(padded.length - digits)}';
  }

  @override
  bool operator ==(Object other) =>
      other is Money && other.cents == cents && other.currency == currency;

  @override
  int get hashCode => Object.hash(cents, currency);

  // No toString on purpose: an amount must never end up in a log or an
  // exception message by accident.
}

/// How many decimals the currency's minor unit has: 2 for EUR and USD, 0 for
/// JPY, 3 for KWD. Unknown codes count as 2. Sure's `*_cents` fields use the
/// same unit.
int minorUnitDigits(String currency) =>
    NumberFormat.simpleCurrency(name: currency).decimalDigits ?? 2;

/// Turns [Money] into text such as `1.234,56 €` (German) or `€1,234.56`
/// (English). The only place where amounts are formatted (plan 3.1).
///
/// The locale decides separators and where the symbol goes. In M2 it is the
/// family's locale; M9 adds an override in the settings.
class MoneyFormat {
  MoneyFormat(String? locale) : locale = resolveLocale(locale);

  /// An `intl` locale name that exists, for example `de` or `pt_BR`.
  final String locale;

  final Map<String, NumberFormat> _formats = {};

  /// Sure sends locales such as `de`, `en` or `pt-BR`. Unknown ones fall back
  /// to English instead of failing.
  static String resolveLocale(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'en';
    final canonical = Intl.canonicalizedLocale(raw.trim());
    return Intl.verifiedLocale(
          canonical,
          NumberFormat.localeExists,
          onFailure: (_) => 'en',
        ) ??
        'en';
  }

  NumberFormat _formatFor(String currency) => _formats.putIfAbsent(
    currency,
    () => NumberFormat.simpleCurrency(locale: locale, name: currency),
  );

  /// The short symbol, for example `€`, for a field label. Falls back to the
  /// code.
  String symbolFor(String currency) => _formatFor(currency).currencySymbol;

  /// An amount the way it is typed into the amount field: digits with the
  /// locale's decimal separator, no grouping and no symbol (for example
  /// `12,50`). The amount field accepts it back unchanged.
  String editable(Money money) {
    final separator = NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP;
    return money.toDecimalString().replaceAll('.', separator);
  }

  String format(Money money) {
    final format = _formatFor(money.currency);
    final digits = format.decimalDigits ?? 2;
    var divisor = 1;
    for (var i = 0; i < digits; i++) {
      divisor *= 10;
    }
    // Display only: the integer is divided once, right here, and the formatter
    // rounds to the currency's digits. For amounts below about 10^13 minor
    // units the result is exact (see test/domain/money_test.dart). No
    // calculation is ever done on this value.
    return format.format(money.cents / divisor);
  }
}
