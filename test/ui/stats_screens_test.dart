// Issue #106: the monthly stats card on home and the stats screen, as widget
// tests with a fake server (not the real one).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/ui/widgets/stats_rings.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';

const nbsp = '\u00A0';
String money(String amount) => '$amount$nbsp€';

void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 12, 17, 10, 0));

  AppHarness? current;
  void uiTest(String name, Future<void> Function(WidgetTester tester) body) {
    testWidgets(name, (tester) async {
      await body(tester);
      current?.sync.appPaused();
      current = null;
    });
  }

  /// December: food 12,50 and bread 5,00 (a subcategory of food) on a1, 7,00
  /// without a category on a2, salary 3.000,00 on a1; a transfer and a
  /// one-time entry that do not count. November: food 40,00.
  FakeSure server() {
    final sure = serverWithAccountsAndCategories();
    sure
      ..addWebTransaction(
        accountId: 'a1',
        date: '2026-12-03',
        cents: 1250,
        categoryId: 'c-food',
      )
      ..addWebTransaction(
        accountId: 'a1',
        date: '2026-12-04',
        cents: 500,
        categoryId: 'c-bread',
      )
      ..addWebTransaction(accountId: 'a2', date: '2026-12-05', cents: 700)
      ..addWebTransaction(
        accountId: 'a1',
        date: '2026-12-01',
        cents: 300000,
        income: true,
        categoryId: 'c-pay',
      )
      ..addWebTransaction(
        accountId: 'a1',
        date: '2026-12-06',
        cents: 99900,
        transfer: true,
      );
    final oneTime = sure.addWebTransaction(
      accountId: 'a1',
      date: '2026-12-07',
      cents: 88800,
      categoryId: 'c-food',
    );
    sure.transactionById(oneTime)!['kind'] = 'one_time';
    sure.addWebTransaction(
      accountId: 'a1',
      date: '2026-11-20',
      cents: 4000,
      categoryId: 'c-food',
    );
    return sure;
  }

  Future<AppHarness> openApp(
    WidgetTester tester, {
    FakeSure? sure,
    Size size = const Size(400, 1000),
    double textScale = 1,
  }) async {
    final h = await startedApp(
      tester,
      sure: sure ?? server(),
      clock: () => now,
      size: size,
      textScale: textScale,
    );
    // The accounts were chosen after the first start: download their month.
    await h.sync.refresh();
    await tester.pumpAndSettle();
    current = h;
    return h;
  }

  Future<void> openStats(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('stats-card')));
    await tester.pumpAndSettle();
  }

  Finder inCard(String text) => find.descendant(
    of: find.byKey(const Key('stats-card')),
    matching: find.text(text),
  );

  Finder row(String key) => find.byKey(Key('stats-row-$key'));

  uiTest('the home card shows this month\'s expenses and income of the '
      'accounts on the home screen, as Sure\'s reports count them', (
    tester,
  ) async {
    final h = await openApp(tester);
    expect(inCard('December 2026'), findsOneWidget);
    // 12,50 + 5,00 + 7,00; the transfer and the one-time entry do not count.
    expect(inCard(money('24,50')), findsOneWidget);
    expect(inCard(money('3.000,00')), findsOneWidget);

    // An account taken off the home screen no longer counts.
    await h.accountsRepo.setShowOnHome('a2', false);
    await tester.pumpAndSettle();
    expect(inCard(money('17,50')), findsOneWidget);
  });

  uiTest('the stats screen: categories of the outer ring, a subcategory in '
      'its parent, the difference; a tap in the centre switches the rings', (
    tester,
  ) async {
    await openApp(tester);
    await openStats(tester);
    expect(find.text('Monthly stats'), findsOneWidget);
    expect(find.byKey(const Key('stats-month')), findsOneWidget);
    expect(find.text('December 2026'), findsOneWidget);

    // Expenses outside: food (with bread) first, then no category.
    expect(row('c-food'), findsOneWidget);
    expect(
      find.descendant(of: row('c-food'), matching: find.text(money('17,50'))),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row('c-food'), matching: find.text('71%')),
      findsOneWidget,
    );
    expect(row(''), findsOneWidget);
    expect(find.text('Uncategorized'), findsOneWidget);
    expect(row('c-pay'), findsNothing);
    expect(find.text('+${money('2.975,50')}'), findsOneWidget);

    // The active side's line is on top in the centre.
    double top(String side) =>
        tester.getTopLeft(find.byKey(Key('stats-centre-$side'))).dy;
    expect(top('expense'), lessThan(top('income')));

    await tester.tap(find.byKey(const Key('stats-rings')));
    await tester.pumpAndSettle();
    expect(row('c-pay'), findsOneWidget);
    expect(row('c-food'), findsNothing);
    expect(top('income'), lessThan(top('expense')));

    await tester.tap(find.byKey(const Key('stats-rings')));
    await tester.pumpAndSettle();
    expect(row('c-food'), findsOneWidget);
  });

  uiTest('a tap on a slice of the outer ring makes its category blink', (
    tester,
  ) async {
    await openApp(tester);
    await openStats(tester);
    final rings = find.byKey(const Key('stats-rings'));
    final box = tester.getRect(rings);
    final geometry = RingGeometry(box.width);
    // Food is 71% of the ring, from the top clockwise: the right side (a
    // quarter turn) is food.
    await tester.tapAt(box.center + Offset(geometry.outerRadius, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final decoration =
        tester.widget<DecoratedBox>(row('c-food')).decoration as BoxDecoration;
    expect(decoration.color!.a, greaterThan(0), reason: 'blinking');
    final other =
        tester.widget<DecoratedBox>(row('')).decoration as BoxDecoration;
    expect(other.color!.a, 0);
    await tester.pumpAndSettle();
    final after =
        tester.widget<DecoratedBox>(row('c-food')).decoration as BoxDecoration;
    expect(after.color!.a, 0, reason: 'the blink ends');
  });

  uiTest('the month before is downloaded when the phone does not have it; the '
      'next arrow stops at this month', (tester) async {
    final h = await openApp(tester);
    await openStats(tester);
    final next = tester.widget<IconButton>(find.byKey(const Key('stats-next')));
    expect(next.onPressed, isNull);

    h.sure.requests.clear();
    await tester.tap(find.byKey(const Key('stats-previous')));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(h.sure.requests, isNotEmpty, reason: 'downloaded on arrival');
    expect(
      find.descendant(of: row('c-food'), matching: find.text(money('40,00'))),
      findsOneWidget,
    );
    expect(find.text('No income in this month.'), findsNothing);

    // Back to December with the arrow.
    await tester.tap(find.byKey(const Key('stats-next')));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
  });

  uiTest('offline, a month the phone does not have says so and offers to '
      'download it later; a swipe changes the month', (tester) async {
    final h = await openApp(tester);
    h.sure.upHosts.clear();
    await h.controller.checkConnection(force: true);
    await tester.pumpAndSettle();
    await openStats(tester);

    // A swipe to the right shows the month before.
    await tester.fling(
      find.byKey(const Key('stats-list')),
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.byKey(const Key('stats-not-downloaded')), findsOneWidget);
    expect(find.text('Not downloaded yet'), findsOneWidget);
    expect(
      find.text('Offline: try again when the server can be reached.'),
      findsOneWidget,
    );
    final back = tester.widget<IconButton>(
      find.byKey(const Key('stats-previous')),
    );
    expect(back.onPressed, isNull, reason: 'one month at a time');

    // Online again: the button downloads it.
    h.sure.upHosts.add('sure.example.ts.net');
    await tester.tap(find.byKey(const Key('stats-download')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('stats-not-downloaded')), findsNothing);
    expect(row('c-food'), findsOneWidget);

    // A swipe to the left goes back to December.
    await tester.fling(
      find.byKey(const Key('stats-list')),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
  });

  uiTest('an entry saved offline counts at once', (tester) async {
    final h = await openApp(tester);
    h.sure.upHosts.clear();
    await h.controller.checkConnection(force: true);
    await tester.pumpAndSettle();
    await h.env.entries.createLocal(
      EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 1000,
        date: '2026-12-17',
        categoryId: 'c-food',
        name: 'Test',
      ),
    );
    await tester.pumpAndSettle();
    expect(inCard(money('34,50')), findsOneWidget);
  });

  uiTest('the largest text on a small phone does not overflow', (tester) async {
    await openApp(tester, size: const Size(320, 640), textScale: 2);
    expect(tester.takeException(), isNull, reason: 'home');
    await tester.ensureVisible(find.byKey(const Key('stats-card')));
    await tester.pumpAndSettle();
    await openStats(tester);
    expect(tester.takeException(), isNull, reason: 'stats');
    await tester.tap(find.byKey(const Key('stats-rings')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'income outside');
  });
}
