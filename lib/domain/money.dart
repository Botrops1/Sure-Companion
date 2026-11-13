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

  @override
  bool operator ==(Object other) =>
      other is Money && other.cents == cents && other.currency == currency;

  @override
  int get hashCode => Object.hash(cents, currency);

  // No toString on purpose: an amount must never end up in a log or an
  // exception message by accident.
}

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
