// Issue #50: search, filters and sorting on the history screen, as widget tests
// (a fake server, not the real one). The matching rules themselves are tested
// in test/domain/history_filter_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';

void main() {
  late DateTime now;
  AppHarness? current;
  setUp(() => now = DateTime(2026, 11, 13, 9, 15));

  void uiTest(String name, Future<void> Function(WidgetTester tester) body) {
    testWidgets(name, (tester) async {
      await body(tester);
      current?.sync.appPaused();
      await finish(tester);
    });
  }

  /// The usual test server, with a merchant and two tags, and five entries from
  /// "the web app" (invented data).
  Future<void> openHistory(WidgetTester tester) async {
    final sure = serverWithAccountsAndCategories()
      ..setTag('t-trip', 'Trip', color: '#3b82f6')
      ..setTag('t-gift', 'Gift', color: '#df4e92')
      ..setMerchant('m-shop', 'Test Shop')
      ..setMerchant('m-bakery', 'Test Bakery');
    sure
      ..addWebTransaction(
        accountId: 'a1',
        date: '2026-11-05',
        cents: 1999,
        name: 'Web shop',
        categoryId: 'c-food',
        merchantId: 'm-shop',
        tagIds: ['t-trip'],
      )
      ..addWebTransaction(
        accountId: 'a2',
        date: '2026-11-12',
        cents: 500,
        name: 'Jar top-up',
        income: true,
        categoryId: 'c-pay',
      )
      ..addWebTransaction(
        accountId: 'a1',
        date: '2026-11-12',
        cents: 300,
        name: 'Coffee',
        categoryId: 'c-bread',
        merchantId: 'm-bakery',
      )
      ..addWebTransaction(
        accountId: 'a1',
        date: '2026-11-02',
        cents: 80000,
        name: 'Rent',
      );
    final h = await startedApp(
      tester,
      sure: sure,
      clock: () => now,
      size: const Size(400, 1400),
    );
    current = h;
    await h.sync.refresh();
    await tester.pumpAndSettle();
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
  }

  const all = ['Web shop', 'Jar top-up', 'Coffee', 'Rent'];

  void expectShown(List<String> names) {
    for (final name in all) {
      expect(
        find.text(name),
        names.contains(name) ? findsOneWidget : findsNothing,
        reason: name,
      );
    }
  }

  Future<void> openFilters(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('history-filters')));
    await tester.pumpAndSettle();
  }

  Future<void> showEntries(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('history-filter-show')));
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  /// The top of a day's header ("YESTERDAY · 2", issue #101).
  double day(WidgetTester tester, String name) =>
      tester.getTopLeft(find.textContaining('${name.toUpperCase()} · ')).dy;

  group('search (issue #50)', () {
    uiTest('finds words in the note, the category, the merchant, the tag '
        'and the account; clearing brings everything back', (tester) async {
      await openHistory(tester);
      expectShown(all);

      Future<void> search(String text) async {
        await tester.enterText(
          find.byKey(const ValueKey('history-search')),
          text,
        );
        await tester.pumpAndSettle();
      }

      await search('coffee');
      expectShown(['Coffee']);
      await search('SAVINGS');
      expectShown(['Jar top-up']);
      await search('bakery');
      expectShown(['Coffee']);
      await search('trip');
      expectShown(['Web shop']);
      await search('food bakery'); // every word has to be found
      expectShown(['Coffee']);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expectShown(all);
    });

    uiTest('nothing found says so and offers to clear the filters', (
      tester,
    ) async {
      await openHistory(tester);
      await tester.enterText(
        find.byKey(const ValueKey('history-search')),
        'zzz',
      );
      await tester.pumpAndSettle();
      expect(find.text('No transactions match'), findsOneWidget);
      expect(find.text('No transactions in this period'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('history-clear-filters')));
      await tester.pumpAndSettle();
      expectShown(all);
    });
  });

  group('filters (issue #50)', () {
    uiTest('type: income only; the chip shows it and removes it', (
      tester,
    ) async {
      await openHistory(tester);
      await openFilters(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Income'));
      await tester.pump();
      await showEntries(tester);
      expectShown(['Jar top-up']);
      expect(find.widgetWithText(InputChip, 'Income'), findsOneWidget);
      // The button says that one filter is on.
      expect(find.byTooltip('Filters, 1 on'), findsOneWidget);

      await tester.tap(find.byTooltip('Remove filter: Income'));
      await tester.pumpAndSettle();
      expectShown(all);
      expect(find.widgetWithText(InputChip, 'Income'), findsNothing);
    });

    uiTest('accounts: a drop-down list with several choices', (tester) async {
      await openHistory(tester);
      await openFilters(tester);
      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Savings'));
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);
      await showEntries(tester);
      expectShown(['Jar top-up']);

      // Both accounts: everything.
      await openFilters(tester);
      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Wallet'));
      await tester.pump();
      expect(find.text('2 selected'), findsOneWidget);
      await showEntries(tester);
      expectShown(all);
    });

    uiTest('category: a parent also finds its subcategories; only what '
        'the entries use is offered', (tester) async {
      await openHistory(tester);
      await openFilters(tester);
      await tester.tap(find.text('Categories'));
      await tester.pumpAndSettle();
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Food › Bread'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
      await tester.tap(find.text('Food'));
      await tester.pump();
      await showEntries(tester);
      expectShown(['Web shop', 'Coffee']);
    });

    uiTest('merchant and tag', (tester) async {
      await openHistory(tester);
      await openFilters(tester);
      await tester.tap(find.text('Merchants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Bakery'));
      await tester.pump();
      await showEntries(tester);
      expectShown(['Coffee']);

      await openFilters(tester);
      await tester.tap(find.text('Reset'));
      await tester.pump();
      await tester.tap(find.text('Tags'));
      await tester.pumpAndSettle();
      expect(find.text('Gift'), findsNothing, reason: 'no entry uses it');
      await tester.tap(find.text('Trip'));
      await tester.pump();
      await showEntries(tester);
      expectShown(['Web shop']);
    });

    uiTest('amount: at least, at most, a range, and a typo is refused', (
      tester,
    ) async {
      await openHistory(tester);
      final min = find.byKey(const ValueKey('history-filter-min'));
      final max = find.byKey(const ValueKey('history-filter-max'));

      await openFilters(tester);
      await tester.enterText(min, '19,99');
      await showEntries(tester);
      expectShown(['Web shop', 'Rent']);
      expect(
        find.widgetWithText(InputChip, 'from 19,99$nbsp€'),
        findsOneWidget,
      );

      await openFilters(tester);
      await tester.enterText(min, '');
      await tester.enterText(max, '5');
      await showEntries(tester);
      expectShown(['Jar top-up', 'Coffee']);

      await openFilters(tester);
      await tester.enterText(min, '5');
      await tester.enterText(max, '19.99');
      await showEntries(tester);
      expectShown(['Web shop', 'Jar top-up']);
      expect(
        find.widgetWithText(InputChip, '5,00$nbsp€ to 19,99$nbsp€'),
        findsOneWidget,
      );

      // A typo stays on the filter screen, with a message.
      await openFilters(tester);
      await tester.enterText(min, 'abc');
      await showEntries(tester);
      expect(find.text('Not an amount'), findsOneWidget);
      expect(find.text('Filters'), findsOneWidget);
      // The other way round is refused too.
      await tester.enterText(min, '30');
      await tester.enterText(max, '10');
      await showEntries(tester);
      expect(
        find.text('The first amount is larger than the second'),
        findsOneWidget,
      );
    });

    uiTest('period: the ready-made choices', (tester) async {
      await openHistory(tester);
      await openFilters(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Last 7 days'));
      await tester.pump();
      await showEntries(tester);
      // 7 to 13 November.
      expectShown(['Jar top-up', 'Coffee']);
      expect(find.widgetWithText(InputChip, 'Last 7 days'), findsOneWidget);

      await openFilters(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Last month'));
      await tester.pump();
      await showEntries(tester);
      expect(find.text('No transactions match'), findsOneWidget);
    });

    uiTest('period: own dates are chosen with a calendar', (tester) async {
      await openHistory(tester);
      await openFilters(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Choose dates'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('history-filter-date-from')));
      await tester.pumpAndSettle();
      // The calendar opens on today's month (the real clock); go to November
      // 2026 first, so the test does not depend on the day it runs.
      final target = DateTime(2026, 11);
      final today = DateTime.now();
      final months =
          (today.year - target.year) * 12 + today.month - target.month;
      for (var i = 0; i < months.abs(); i++) {
        await tester.tap(
          find.byTooltip(months > 0 ? 'Previous month' : 'Next month'),
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('4'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('04.11.2026'), findsOneWidget);
      await showEntries(tester);
      expectShown(['Web shop', 'Jar top-up', 'Coffee']);
      expect(find.widgetWithText(InputChip, '04.11.2026 – …'), findsOneWidget);
    });

    uiTest('Reset empties the filter screen; "Clear all filters" empties '
        'the history', (tester) async {
      await openHistory(tester);
      await openFilters(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Income'));
      await tester.pump();
      await tester.tap(find.text('Reset'));
      await tester.pump();
      await showEntries(tester);
      expectShown(all);
      expect(find.byTooltip('Filters'), findsOneWidget);

      await openFilters(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Expense'));
      await tester.pump();
      await showEntries(tester);
      expectShown(['Web shop', 'Coffee', 'Rent']);
      await tester.tap(find.byKey(const ValueKey('history-clear-chips')));
      await tester.pumpAndSettle();
      expectShown(all);
    });

    uiTest('the search and the filters work together', (tester) async {
      await openHistory(tester);
      await openFilters(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Expense'));
      await tester.pump();
      await showEntries(tester);
      await tester.enterText(
        find.byKey(const ValueKey('history-search')),
        'test',
      );
      await tester.pumpAndSettle();
      // "test" is in the names of both accounts and merchants.
      expectShown(['Web shop', 'Coffee', 'Rent']);
      await tester.enterText(
        find.byKey(const ValueKey('history-search')),
        'rent',
      );
      await tester.pumpAndSettle();
      expectShown(['Rent']);
    });
  });

  group('sorting (issue #50)', () {
    Future<void> sortBy(WidgetTester tester, String label) async {
      await tester.tap(find.byKey(const ValueKey('history-sort')));
      await tester.pumpAndSettle();
      // The item is the whole menu row; the text is only part of it.
      await tester.tap(find.text(label), warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    uiTest('by date, newest or oldest first, with the days as headers', (
      tester,
    ) async {
      await openHistory(tester);
      expect(day(tester, 'Yesterday'), lessThan(day(tester, 'Thu 05.11.')));
      await sortBy(tester, 'Date, oldest first');
      expect(day(tester, 'Mon 02.11.'), lessThan(day(tester, 'Thu 05.11.')));
      expect(day(tester, 'Thu 05.11.'), lessThan(day(tester, 'Yesterday')));
      expect(top(tester, 'Rent'), lessThan(top(tester, 'Coffee')));
      await sortBy(tester, 'Date, newest first');
      expect(day(tester, 'Yesterday'), lessThan(day(tester, 'Mon 02.11.')));
    });

    uiTest('by amount: one flat list, each line says its date', (tester) async {
      await openHistory(tester);
      await sortBy(tester, 'Amount, largest first');
      expect(top(tester, 'Rent'), lessThan(top(tester, 'Web shop')));
      expect(top(tester, 'Web shop'), lessThan(top(tester, 'Jar top-up')));
      expect(top(tester, 'Jar top-up'), lessThan(top(tester, 'Coffee')));
      // No day headers; the date is in the line.
      expect(find.text('02.11.2026'), findsNothing);
      expect(find.textContaining('02.11.2026 · Test Wallet'), findsOneWidget);

      await sortBy(tester, 'Amount, smallest first');
      expect(top(tester, 'Coffee'), lessThan(top(tester, 'Jar top-up')));
      expect(top(tester, 'Web shop'), lessThan(top(tester, 'Rent')));
    });

    uiTest('sorting works on the filtered list', (tester) async {
      await openHistory(tester);
      await openFilters(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Expense'));
      await tester.pump();
      await showEntries(tester);
      await sortBy(tester, 'Amount, smallest first');
      expectShown(['Web shop', 'Coffee', 'Rent']);
      expect(top(tester, 'Coffee'), lessThan(top(tester, 'Web shop')));
    });
  });

  group('looks', () {
    uiTest('the search row and the filter screen fit a small phone with '
        'large text', (tester) async {
      final sure = serverWithAccountsAndCategories()
        ..addWebTransaction(
          accountId: 'a1',
          date: '2026-11-05',
          cents: 1999,
          name: 'Web shop',
          categoryId: 'c-food',
        );
      final h = await startedApp(
        tester,
        sure: sure,
        clock: () => now,
        size: const Size(320, 640),
        textScale: 2,
      );
      current = h;
      await h.sync.refresh();
      await tester.pumpAndSettle();
      // At this size the history card is below the fold of the home screen.
      await openHistoryFromHome(tester);
      expect(tester.takeException(), isNull, reason: 'history');
      await tester.tap(find.byKey(const ValueKey('history-filters')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'filter screen');
      // The screen on top (the history screen is still underneath).
      final filterList = find
          .descendant(
            of: find.byType(Scaffold).last,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.widgetWithText(ChoiceChip, 'Last 30 days'),
        200,
        scrollable: filterList,
      );
      await tester.ensureVisible(
        find.widgetWithText(ChoiceChip, 'Last 30 days'),
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Last 30 days'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('history-filter-min')),
        200,
        scrollable: filterList,
      );
      await tester.enterText(
        find.byKey(const ValueKey('history-filter-min')),
        '1',
      );
      await tester.tap(find.byKey(const ValueKey('history-filter-show')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InputChip, 'Last 30 days'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'chips');
    });
  });
}
