import 'money.dart';

/// One entry of the "Number format" setting: a locale the user can pick to
/// write amounts the way they like, instead of the family's locale from Sure.
///
/// Only numbers are affected. Dates keep the family's date format, and the
/// app's text stays English (there is only one translation so far).
class NumberFormatChoice {
  const NumberFormatChoice(this.locale, this.name);

  /// An `intl` locale name. Never null: "same as Sure" is the absence of a choice.
  final String locale;

  /// The language's own name, so it is recognisable in any app language.
  final String name;
}

/// The formats offered. A short list on purpose: these are the ones people
/// around the owner use, and each one is checked by a test (`MoneyFormat` must
/// know it). Adding one is a line here.
const List<NumberFormatChoice> numberFormatChoices = [
  NumberFormatChoice('en', 'English (US)'),
  NumberFormatChoice('en_GB', 'English (UK)'),
  NumberFormatChoice('de', 'Deutsch'),
  NumberFormatChoice('fr', 'Français'),
  NumberFormatChoice('es', 'Español'),
  NumberFormatChoice('it', 'Italiano'),
  NumberFormatChoice('nl', 'Nederlands'),
  NumberFormatChoice('pt_BR', 'Português (Brasil)'),
];

/// The choice stored under [locale], or null when it is not on the list (an
/// old or hand-edited value): the app then behaves as "same as Sure".
NumberFormatChoice? numberFormatChoiceFor(String? locale) {
  if (locale == null) return null;
  for (final choice in numberFormatChoices) {
    if (choice.locale == locale) return choice;
  }
  return null;
}

/// A made-up amount written in [locale], to show what a choice looks like
/// (`€1,234.56` or `1.234,56 €`). Test data only: the amount is not real.
String numberFormatExample(String? locale, String currency) =>
    MoneyFormat(locale).format(Money(123456, currency));
