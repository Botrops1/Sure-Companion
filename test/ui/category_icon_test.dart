// M6 step 1: categories show Sure's colours and icons.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sure_companion/domain/category.dart';
import 'package:sure_companion/ui/category_icon_table.dart';
import 'package:sure_companion/ui/widgets/category_avatar.dart';

void main() {
  test('every icon Sure offers for categories is in the table', () {
    // Category.icon_codes in Sure v0.7.6, plus the two its defaults use.
    const sure = '''
ambulance apple award baby badge-dollar-sign banknote barcode bar-chart-3 bath
battery bed-single beer bike bluetooth bone book book-open briefcase building bus
cake calculator calendar-heart calendar-range camera car cat chart-line
circle-dollar-sign circle-parking coffee coins compass cookie cooking-pot
credit-card dices dog drama drill droplet drum dumbbell film flame flower flower-2
fuel gamepad-2 gem gift glasses globe graduation-cap hammer hand-heart
hand-helping heart-handshake handshake headphones heart heart-pulse home hotel
house ice-cream-cone key landmark laptop leaf lightbulb luggage mail map-pin
martini mic monitor moon music package palette party-popper paw-print pen pencil
percent phone pie-chart piggy-bank pill pizza plane plug popcorn power printer
puzzle receipt receipt-text ribbon scale scissors settings shield shield-plus
shirt shopping-bag shopping-basket shopping-cart smartphone sparkles sprout
stethoscope store sun tablet-smartphone tag target tent thermometer ticket train
trees tree-palm trending-up trophy truck tv umbrella undo-2 unplug users utensils
video wallet wallet-cards waves wifi wine wrench zap circle-dashed shapes''';
    final names = sure.split(RegExp(r'\s+')).where((s) => s.isNotEmpty);
    expect(names.length, greaterThan(140));
    for (final name in names) {
      expect(sureCategoryIcons.containsKey(name), isTrue, reason: name);
    }
    expect(sureCategoryIcons['shopping-cart'], LucideIcons.shoppingCart);
  });

  test('hex colours: only #rrggbb counts', () {
    expect(parseHexColor('#e99537'), const Color(0xFFE99537));
    expect(parseHexColor(' #4DA568 '), const Color(0xFF4DA568));
    expect(parseHexColor('e99537'), isNull);
    expect(parseHexColor('#fff'), isNull);
    expect(parseHexColor('red'), isNull);
    expect(parseHexColor(null), isNull);
  });

  test('text on a colour is readable', () {
    expect(onColor(const Color(0xFFFFFFFF)), Colors.black);
    expect(onColor(const Color(0xFF000000)), Colors.white);
  });

  testWidgets('a known icon is drawn in the category colour on a tint of it '
      '(issue #101); an unknown one falls back to the first letter', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            CategoryAvatar(
              EntryCategory(
                id: 'a',
                name: 'Groceries',
                color: '#e99537',
                icon: 'shopping-cart',
              ),
            ),
            CategoryAvatar(
              EntryCategory(
                id: 'b',
                name: 'Zoo',
                color: '#4da568',
                icon: 'not-an-icon',
              ),
            ),
            CategoryAvatar(EntryCategory(id: 'c', name: 'Plain')),
          ],
        ),
      ),
    );
    expect(find.byIcon(LucideIcons.shoppingCart), findsOneWidget);
    expect(find.text('Z'), findsOneWidget);
    expect(find.text('P'), findsOneWidget, reason: 'no colour, no icon');
    final scheme = Theme.of(tester.element(find.text('Z'))).colorScheme;
    final decorations = tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color)
        .toList();
    expect(decorations.first, categoryTint(const Color(0xFFE99537), scheme));
    expect(decorations[1], categoryTint(const Color(0xFF4DA568), scheme));
    expect(decorations[2], scheme.surfaceContainerHighest);
    // The icon and the letter are in the category's colour.
    expect(
      tester.widget<Icon>(find.byIcon(LucideIcons.shoppingCart)).color,
      const Color(0xFFE99537),
    );
    expect(
      tester.widget<Text>(find.text('Z')).style?.color,
      const Color(0xFF4DA568),
    );
  });
}
