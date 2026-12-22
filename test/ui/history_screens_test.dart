// M5 test steps, as automated widget tests (with a fake server, not the real
// one): the history, editing, deleting, conflicts, "re-create or discard",
// moving to another account and "pick a replacement".
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/ui/widgets/entry_row.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';

/// A widget test that lets the delayed balance refresh (10 s after a send) and
/// the snack bars run out at the end, so no timer is left over.
void uiTest(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    // The app is closed: no retry timers are left.
    _current?.sync.appPaused();
    await finish(tester);
  });
}

AppHarness? _current;

/// A waiting entry in the history: a clock badge on its icon, and the words
/// for a screen reader (issue #87, U24; it was a third line of text).
Finder waitingMark(String text) => find.byWidgetPredicate(
  (w) => w is Semantics && (w.properties.label?.startsWith(text) ?? false),
);

/// [finder] inside a transaction line, not in a day's total (issue #101: a
/// day with one line shows the same amount as its total).
Finder inRow(Finder finder) =>
    find.descendant(of: find.byType(EntryRow), matching: finder);

void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 11, 13, 9, 15));

  Future<AppHarness> openApp(
    WidgetTester tester, {
    bool offline = false,
    FakeSure? sure,
    Size size = const Size(400, 1400),
    double textScale = 1,
  }) async {
    final h = await startedApp(
      tester,
      sure: sure,
      clock: () => now,
      offlineAtStart: offline,
      size: size,
      textScale: textScale,
    );
    _current = h;
    return h;
  }

  EntryDraft draft({
    String accountId = 'a1',
    int cents = 1250,
    String categoryId = 'c-food',
    String name = 'Bread',
    EntryType type = EntryType.expense,
  }) => EntryDraft(
    type: type,
    accountId: accountId,
    currency: 'EUR',
    amountCents: cents,
    date: '2026-11-13',
    categoryId: categoryId,
    name: name,
  );

  /// An entry that is on the server and `synced` on the phone (the dates are
  /// fixed, not "today", so the tests do not depend on the day they run).
  Future<Entry> seedSynced(AppHarness h, {EntryDraft? d}) async {
    now = now.add(const Duration(seconds: 1));
    final e = await h.env.entries.createLocal(d ?? draft());
    await h.sync.syncNow();
    final entry = (await h.env.entries.byId(e.localId))!;
    expect(entry.syncState, SyncState.synced);
    h.sure.requests.clear();
    return entry;
  }

  Future<void> openHistory(WidgetTester tester) async {
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
  }

  Future<void> tapEntry(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  String money(String amount) => '$amount$nbsp€';

  /// Lets a send finish and the snack bar and the balance refresh pass.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('the history screen (plan screen 7)', () {
    uiTest('home has a way in; the month and the family\'s date format '
        'are shown', (tester) async {
      await openApp(tester);
      // Issue #88: the recent entries and "See all" instead of a card.
      expect(find.text('Recent transactions'), findsOneWidget);
      await openHistory(tester);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('No transactions in this period'), findsOneWidget);
    });

    uiTest('entries from the web app are downloaded and grouped by day, '
        'newest day first, with the account filter', (tester) async {
      final h = await openApp(tester);
      h.sure
        ..addWebTransaction(
          accountId: 'a1',
          date: '2026-11-05',
          cents: 1999,
          name: 'Web shop',
          categoryId: 'c-food',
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
          categoryId: 'c-food',
        )
        // Last month: not in this month's history.
        ..addWebTransaction(
          accountId: 'a1',
          date: '2026-10-31',
          cents: 700,
          name: 'October thing',
        );
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);

      // Issue #101: each day is a box with Sure's header: the day in
      // capitals, a dot, the number of lines, and the day's total.
      expect(find.text('YESTERDAY · 2'), findsOneWidget);
      expect(find.text('THU 05.11. · 1'), findsOneWidget);
      expect(find.text('Web shop'), findsOneWidget);
      expect(find.text('Jar top-up'), findsOneWidget);
      expect(find.text('Coffee'), findsOneWidget);
      expect(find.text('October thing'), findsNothing);
      // -19,99 is the line and the total of its day.
      expect(find.text(money('-19,99')), findsNWidgets(2));
      expect(find.text(money('5,00')), findsOneWidget); // income, no minus
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('day-total-2026-11-12')))
            .data,
        money('2,00'),
        reason: 'income 5,00 minus coffee 3,00',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('day-total-2026-11-05')))
            .data,
        money('-19,99'),
      );
      // A screen reader hears the header in normal words.
      expect(
        find.bySemanticsLabel(
          'Yesterday, 2 transactions, total ${money('2,00')}',
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('YESTERDAY · 2')).dy,
        lessThan(tester.getTopLeft(find.text('THU 05.11. · 1')).dy),
        reason: 'newest day first',
      );

      // The account filter moved into the filters (issue #50); its own tests
      // are in history_filter_screens_test.dart.
    });

    uiTest('a waiting entry is marked with how long it has waited', (
      tester,
    ) async {
      final h = await openApp(tester, offline: true);
      await h.env.entries.createLocal(draft());
      await tester.pumpAndSettle();
      await openHistory(tester);
      expect(find.text('Bread'), findsOneWidget);
      expect(find.byKey(const ValueKey('entry-badge-waiting')), findsOneWidget);
      expect(
        waitingMark('Waiting · unsynced for less than 1 min'),
        findsOneWidget,
      );
    });

    uiTest('pulling down downloads the month again', (tester) async {
      final h = await openApp(tester);
      await openHistory(tester);
      expect(find.text('Web shop'), findsNothing);
      h.sure.addWebTransaction(
        accountId: 'a1',
        date: '2026-11-05',
        cents: 1999,
        name: 'Web shop',
      );
      await tester.fling(
        find.text('No transactions in this period'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Web shop'), findsOneWidget);
    });

    uiTest('a split from the web app is shown but only says why it '
        'cannot be changed', (tester) async {
      final h = await openApp(tester);
      h.sure.addWebTransaction(
        accountId: 'a1',
        date: '2026-11-05',
        cents: 1999,
        name: 'Split parent',
        splitParent: true,
      );
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);
      expect(find.text('Split · change it in the web app'), findsOneWidget);
      await tapEntry(tester, 'Split parent');
      expect(find.text('Only shown here'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsNothing);
    });
  });

  group('issue #19: load older months', () {
    uiTest('one tap loads one month, shown view-only; an empty month '
        'says so; offline says so', (tester) async {
      final h = await openApp(tester);
      h.sure
        ..addWebTransaction(
          accountId: 'a1',
          date: '2026-10-20',
          cents: 700,
          name: 'October lunch',
          categoryId: 'c-food',
        )
        ..addWebTransaction(
          accountId: 'a1',
          date: '2026-08-03',
          cents: 900,
          name: 'August lunch',
          categoryId: 'c-food',
        );
      await openHistory(tester);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('October lunch'), findsNothing);

      final button = find.text('Load one older month');
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('October – November 2026'), findsOneWidget);
      expect(find.text('October lunch'), findsOneWidget);
      expect(find.text('Older month · view only'), findsOneWidget);
      expect(find.text('August lunch'), findsNothing);

      // September is empty: a message, and the range moves on.
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        find.text('The server has no transactions in that month.'),
        findsOneWidget,
      );
      expect(find.text('September – November 2026'), findsOneWidget);

      // Tapping the older entry says why it cannot be changed.
      await tapEntry(tester, 'October lunch');
      expect(find.text('Only shown here'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsNothing);

      // Offline: a message and nothing changes.
      h.sure.upHosts.clear();
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'The server cannot be reached. Older months need a connection.',
        ),
        findsOneWidget,
      );
      expect(find.text('September – November 2026'), findsOneWidget);
    });
  });

  group('M5 step 1: edit a waiting entry offline, only the final version '
      'arrives', () {
    uiTest('two edits in the form, then online: one create', (tester) async {
      final h = await openApp(tester, offline: true);
      await h.env.entries.createLocal(draft());
      await tester.pumpAndSettle();
      await openHistory(tester);

      await tapEntry(tester, 'Bread');
      expect(find.text('Edit transaction'), findsOneWidget);
      // The form starts with what the entry holds.
      expect(find.widgetWithText(TextField, '12,50'), findsOneWidget);
      await typeAmount(tester, '15,00');
      await save(tester);
      await tester.pumpAndSettle(const Duration(seconds: 12));
      expect(inRow(find.text(money('-15,00'))), findsOneWidget);

      await tapEntry(tester, 'Bread');
      await typeAmount(tester, '17,50');
      await save(tester);
      await tester.pumpAndSettle(const Duration(seconds: 12));
      expect(inRow(find.text(money('-17,50'))), findsOneWidget);
      expect(h.sure.createCalls, isEmpty);

      // Back online.
      h.sure.upHosts.add('sure.example.ts.net');
      await h.sync.refresh();
      await tester.pumpAndSettle();
      expect(h.sure.createdBodies, hasLength(1));
      expect(h.sure.createdBodies.single['amount'], '17.50');
      expect(h.sure.patchCalls, isEmpty);
      await finish(tester);
    });
  });

  group('M5 step 2: edit a synced entry', () {
    uiTest('changing the amount changes it on the server', (tester) async {
      final h = await openApp(tester);
      await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);

      await tapEntry(tester, 'Bread');
      await typeAmount(tester, '20,00');
      await save(tester);
      await settle(tester);
      expect(find.text('Saved and sent to Sure ✓'), findsOneWidget);
      expect(h.sure.transactions.single['amount_cents'], 2000);
      expect(h.sure.patchCalls, hasLength(1));
      await finish(tester);
      expect(inRow(find.text(money('-20,00'))), findsOneWidget);
    });

    uiTest('saving without a change sends nothing', (tester) async {
      final h = await openApp(tester);
      await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);
      await tapEntry(tester, 'Bread');
      await save(tester);
      await tester.pumpAndSettle();
      expect(h.sure.patchCalls, isEmpty);
      expect(h.sure.getOneCalls, isEmpty);
      expect(find.text('Edit transaction'), findsNothing);
    });

    uiTest('offline: the change waits and is marked', (tester) async {
      final h = await openApp(tester);
      await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      h.sure.upHosts.clear();
      await h.controller.checkConnection(force: true);
      await tester.pumpAndSettle();
      await openHistory(tester);

      await tapEntry(tester, 'Bread');
      await typeAmount(tester, '20,00');
      await save(tester);
      await tester.pumpAndSettle(const Duration(seconds: 12));
      expect(find.byKey(const ValueKey('entry-badge-waiting')), findsOneWidget);
      expect(
        waitingMark('Waiting · unsynced for less than 1 min'),
        findsOneWidget,
      );
      expect(h.sure.patchCalls, isEmpty);
    });

    uiTest('an entry named after its category follows a new category', (
      tester,
    ) async {
      final h = await openApp(tester);
      await seedSynced(h, d: draft(name: 'Food'));
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);

      await tapEntry(tester, 'Food');
      // The category field (its label; "Food" is also the note's text).
      await scrollTo(tester, find.text('Category'));
      await tester.ensureVisible(find.text('Category'));
      await tester.tap(find.text('Category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salary'));
      await tester.pumpAndSettle();
      await save(tester);
      await settle(tester);
      expect(h.sure.transactions.single['name'], 'Salary');
      expect(h.sure.transactions.single['category']['id'], 'c-pay');
      await finish(tester);
    });
  });

  group('M5 step 3: changed in the web app, then edited on the phone', () {
    Future<AppHarness> conflictedApp(WidgetTester tester) async {
      final h = await openApp(tester);
      final e = await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      h.sure.editOnWeb(e.serverId!, cents: 7777); // the web app
      await openHistory(tester);
      await tapEntry(tester, 'Bread');
      await scrollTo(
        tester,
        find.widgetWithText(TextField, 'Description (optional)'),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Description (optional)'),
        'Rolls',
      );
      await save(tester);
      await settle(tester);
      return h;
    }

    uiTest('the conflict screen shows both versions and nothing was '
        'sent', (tester) async {
      final h = await conflictedApp(tester);
      expect(
        find.textContaining('also changed or deleted in the web app'),
        findsOneWidget,
      );
      expect(h.sure.patchCalls, isEmpty);
      await finish(tester);
      expect(find.text('Needs your attention'), findsOneWidget);

      await tapEntry(tester, 'Rolls');
      expect(find.text('Changed in two places'), findsOneWidget);
      expect(find.text('On this phone'), findsOneWidget);
      expect(find.text('On the server'), findsOneWidget);
      // The lines that differ carry a marker, so the difference is not only a
      // colour.
      expect(find.textContaining(money('-12,50')), findsOneWidget);
      expect(find.textContaining(money('-77,77')), findsOneWidget);
      expect(find.text('Keep phone version'), findsOneWidget);
      expect(find.text('Keep server version'), findsOneWidget);
      expect(find.text('Edit…'), findsOneWidget);
    });

    uiTest('"Keep phone version" sends the phone version', (tester) async {
      final h = await conflictedApp(tester);
      await finish(tester);
      await tapEntry(tester, 'Rolls');
      await tester.tap(find.text('Keep phone version'));
      await tester.pumpAndSettle();
      await finish(tester);
      expect(h.sure.transactions.single['name'], 'Rolls');
      expect(h.sure.transactions.single['amount_cents'], 1250);
      expect(find.text('Needs your attention'), findsNothing);
    });

    uiTest('"Keep server version" takes over the server\'s', (tester) async {
      final h = await conflictedApp(tester);
      await finish(tester);
      await tapEntry(tester, 'Rolls');
      await tester.tap(find.text('Keep server version'));
      await tester.pumpAndSettle();
      await finish(tester);
      expect(h.sure.patchCalls, isEmpty);
      expect(find.text('Bread'), findsOneWidget);
      expect(inRow(find.text(money('-77,77'))), findsOneWidget);
      expect(find.text('Needs your attention'), findsNothing);
    });

    uiTest('"Edit…" starts from the server version', (tester) async {
      final h = await conflictedApp(tester);
      await finish(tester);
      await tapEntry(tester, 'Rolls');
      await tester.tap(find.text('Edit…'));
      await tester.pumpAndSettle();
      expect(
        find.text('Starting from the version on the server.'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextField, '77,77'), findsOneWidget);
      await typeAmount(tester, '70,00');
      await save(tester);
      await settle(tester);
      await finish(tester);
      expect(h.sure.transactions.single['amount_cents'], 7000);
      expect(h.sure.transactions.single['name'], 'Bread');
    });
  });

  group('M5 step 4: delete', () {
    uiTest('swipe, confirm: gone on the server and the list', (tester) async {
      final h = await openApp(tester);
      await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);

      await tester.drag(find.text('Bread'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Delete this transaction?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pump();
      await settle(tester);
      expect(find.text('Deleted on Sure ✓'), findsOneWidget);
      expect(h.sure.transactions, isEmpty);
      await finish(tester);
      expect(find.text('Bread'), findsNothing);
    });

    uiTest('cancel keeps everything', (tester) async {
      final h = await openApp(tester);
      await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);
      await tester.drag(find.text('Bread'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Bread'), findsOneWidget);
      expect(h.sure.deleteCalls, isEmpty);
    });

    uiTest('from the edit form: the wording says what happens', (tester) async {
      final h = await openApp(tester);
      await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);
      await tapEntry(tester, 'Bread');
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('removed from this phone now, and from Sure'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      await settle(tester);
      expect(h.sure.transactions, isEmpty);
      await finish(tester);
    });

    uiTest('an entry that never left the phone is just removed, with '
        'its own wording', (tester) async {
      final h = await openApp(tester, offline: true);
      await h.env.entries.createLocal(draft());
      await tester.pumpAndSettle();
      await openHistory(tester);
      await tester.drag(find.text('Bread'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('never sent to Sure, so it is simply removed'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Deleted.'), findsOneWidget);
      expect(find.text('Bread'), findsNothing);
      expect(h.sure.requests.where((r) => r.method != 'GET'), isEmpty);
      await finish(tester);
    });

    uiTest('offline: deleted on the phone at once, the delete waits', (
      tester,
    ) async {
      final h = await openApp(tester);
      await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      h.sure.upHosts.clear();
      await h.controller.checkConnection(force: true);
      await tester.pumpAndSettle();
      await openHistory(tester);
      await tester.drag(find.text('Bread'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pump();
      await settle(tester);
      expect(
        find.textContaining('removed on Sure as soon as the server can be'),
        findsOneWidget,
      );
      expect(find.text('Bread'), findsNothing);
      expect(h.sure.transactions, hasLength(1));

      // Still listed on the waiting screen until it is done.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await ensureStatusCardOpen(tester);
      expect(
        find.textContaining('1 transaction is waiting to be sent to Sure'),
        findsOneWidget,
      );
      await finish(tester);

      h.sure.upHosts.add('sure.example.ts.net');
      await h.sync.refresh();
      await tester.pumpAndSettle();
      expect(h.sure.transactions, isEmpty);
    });
  });

  group('M5 step 5: deleted in the web app, then edited on the phone', () {
    Future<AppHarness> goneApp(WidgetTester tester) async {
      final h = await openApp(tester);
      final e = await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      h.sure.deleteOnWeb(e.serverId!);
      await openHistory(tester);
      await tapEntry(tester, 'Bread');
      await typeAmount(tester, '20,00');
      await save(tester);
      await settle(tester);
      await finish(tester);
      return h;
    }

    uiTest('"re-create or discard?"; re-create makes a new transaction', (
      tester,
    ) async {
      final h = await goneApp(tester);
      await tapEntry(tester, 'Bread');
      expect(find.text('Deleted in the web app'), findsOneWidget);
      expect(find.text('Re-create it'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);
      await tester.tap(find.text('Re-create it'));
      await tester.pumpAndSettle();
      await finish(tester);
      expect(h.sure.transactions, hasLength(1));
      expect(h.sure.transactions.single['amount_cents'], 2000);
      expect(find.text('Needs your attention'), findsNothing);
    });

    uiTest('discard asks first, then the entry is gone from the phone', (
      tester,
    ) async {
      final h = await goneApp(tester);
      await tapEntry(tester, 'Bread');
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this transaction?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Bread'), findsNothing);
      expect(h.sure.transactions, isEmpty);
      await finish(tester);
    });
  });

  group('M5 step 6: move a synced entry to another account', () {
    uiTest('the old one disappears, a new one appears', (tester) async {
      final h = await openApp(tester);
      final e = await seedSynced(h);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);
      await tapEntry(tester, 'Bread');

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Savings').last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('deletes it in Sure and creates it again'),
        findsOneWidget,
      );
      await save(tester);
      await settle(tester);
      await finish(tester);

      expect(h.sure.transactionById(e.serverId!), isNull);
      expect(h.sure.transactions, hasLength(1));
      expect(h.sure.transactions.single['account']['id'], 'a2');
      expect(h.sure.transactions.single['amount_cents'], 1250);
      expect(find.text('Bread'), findsOneWidget);
      expect(find.textContaining('Test Savings'), findsWidgets);
    });
  });

  group('M5 step 7: a category deleted in the web app while an entry '
      'waited', () {
    uiTest('"pick a replacement" lets it go', (tester) async {
      final sure = serverWithAccountsAndCategories()
        ..setCategory('c-fun', 'Fun');
      final h = await openApp(tester, offline: true, sure: sure);
      // The phone knows the category (downloaded at the first start).
      await h.controller.checkConnection(force: true, refreshLookups: true);
      expect(h.sure.categories.any((c) => c['id'] == 'c-fun'), isTrue);
      await h.env.entries.createLocal(draft(categoryId: 'c-fun'));
      await tester.pumpAndSettle();

      sure.removeCategory('c-fun');
      sure.upHosts.add('sure.example.ts.net');
      await h.sync.refresh();
      await tester.pumpAndSettle();
      expect(sure.createCalls, isEmpty);
      await ensureStatusCardOpen(tester);
      expect(
        find.textContaining('1 transaction needs your attention'),
        findsOneWidget,
      );
      await closeStatusCard(tester);

      await openHistory(tester);
      expect(find.text('Needs your attention'), findsOneWidget);
      await tapEntry(tester, 'Bread');
      expect(find.text('The category is gone'), findsOneWidget);
      await tester.tap(find.text('Choose a category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salary'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use this category'));
      await tester.pumpAndSettle();
      await finish(tester);

      expect(sure.createdBodies.single['category_id'], 'c-pay');
      expect(find.text('Needs your attention'), findsNothing);
    });
  });

  group('a small phone with the largest text', () {
    uiTest('history, the edit form and the resolve screen do not overflow', (
      tester,
    ) async {
      final h = await openApp(tester, size: const Size(320, 640), textScale: 2);
      final e = await seedSynced(
        h,
        d: draft(name: 'A rather long description of a purchase'),
      );
      await h.sync.refresh();
      await tester.pumpAndSettle();
      h.sure.editOnWeb(e.serverId!, cents: 7777);
      expect(tester.takeException(), isNull, reason: 'home');

      await openHistoryFromHome(tester);
      expect(tester.takeException(), isNull, reason: 'history');

      // The month line and the chips take room at this size: scroll to it.
      await tester.ensureVisible(find.textContaining('A rather long'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('A rather long'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'edit form');
      await typeAmount(tester, '20,00');
      // Scroll the list of the screen on top (the first one in the tree is the
      // home screen underneath).
      final top = find
          .descendant(
            of: find.byType(Scaffold).last,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(find.text('Save'), 200, scrollable: top);
      // A lazily built list only knows its real length after a second look.
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await settle(tester);
      await tester.pump(const Duration(seconds: 12));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'after saving');

      await tester.ensureVisible(find.textContaining('A rather long'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('A rather long'));
      await tester.pumpAndSettle();
      expect(find.text('Changed in two places'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'resolve screen');
      await tester.scrollUntilVisible(
        find.text('Edit…'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(Scaffold).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(tester.takeException(), isNull, reason: 'resolve, scrolled');
    });
  });

  group('the waiting and problems screen with changes and deletes', () {
    uiTest('a waiting change and a waiting delete are listed in plain '
        'words; tapping a change opens the form', (tester) async {
      final h = await openApp(tester);
      final a = await seedSynced(h, d: draft(name: 'Bread'));
      final b = await seedSynced(h, d: draft(name: 'Milk', cents: 99));
      await h.sync.refresh();
      await tester.pumpAndSettle();
      h.sure.upHosts.clear();
      await h.controller.checkConnection(force: true);
      await tester.pumpAndSettle();
      await h.env.entries.updateLocal(a.localId, draft(cents: 2000));
      await h.env.entries.requestDelete(b.localId);
      await tester.pumpAndSettle();

      await openWaitingList(tester);
      expect(find.text('Bread'), findsOneWidget);
      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('Your change is waiting to be sent.'), findsOneWidget);
      expect(
        find.text(
          'You deleted this transaction. The delete is waiting to be sent.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Bread'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);
    });
  });
}
