import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/money.dart';
import 'package:sure_companion/domain/number_format_choice.dart';

const nbsp = ' ';

void main() {
  test('every offered locale exists in intl (it is not silently English)', () {
    for (final choice in numberFormatChoices) {
      expect(
        MoneyFormat.resolveLocale(choice.locale),
        choice.locale,
        reason: choice.name,
      );
    }
  });

  test('the locales are unique and the names are shown in their language', () {
    final locales = numberFormatChoices.map((c) => c.locale).toList();
    expect(locales.toSet().length, locales.length);
    expect(numberFormatChoices.map((c) => c.name), contains('Deutsch'));
  });

  test('examples: English €1,234.56, German 1.234,56 €', () {
    expect(numberFormatExample('en', 'EUR'), '€1,234.56');
    expect(numberFormatExample('de', 'EUR'), '1.234,56$nbsp€');
    expect(numberFormatExample('de', 'USD'), '1.234,56$nbsp\$');
  });

  test('examples of different choices look different where they should', () {
    final examples = {
      for (final c in numberFormatChoices)
        c.locale: numberFormatExample(c.locale, 'EUR'),
    };
    expect(examples['en'], isNot(examples['de']));
    expect(examples['fr'], isNot(examples['en']));
  });

  test(
    '"same as Sure" is the family locale, and an unknown one is English',
    () {
      expect(numberFormatExample('de', 'EUR'), '1.234,56$nbsp€');
      expect(numberFormatExample(null, 'EUR'), '€1,234.56');
      expect(numberFormatExample('xx-unknown', 'EUR'), '€1,234.56');
    },
  );

  test('numberFormatChoiceFor finds a choice, and only a listed one', () {
    expect(numberFormatChoiceFor('de')?.name, 'Deutsch');
    expect(numberFormatChoiceFor('pt_BR')?.name, 'Português (Brasil)');
    expect(numberFormatChoiceFor('tlh'), isNull);
    expect(numberFormatChoiceFor(null), isNull);
  });

  test('the amount field accepts what the chosen format shows', () {
    final english = MoneyFormat('en');
    final german = MoneyFormat('de');
    expect(english.editable(const Money(1250, 'EUR')), '12.50');
    expect(german.editable(const Money(1250, 'EUR')), '12,50');
  });
}
