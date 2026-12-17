// M3 test steps, as automated widget tests (with a fake server, not the real
// one).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';

import '../support/entry_steps.dart';

void main() {
  group('issue #18: what is left of the budget, under the category', () {
    String monthStart() {
      final today = DateTime.now();
      return isoDate(DateTime(today.year, today.month, 1));
    }

    testWidgets('shows "left in", then "over budget"; nothing for income '
        'or a category without a budget', (tester) async {
      final sure = serverWithAccountsAndCategories()
        ..setBudget('b1', monthStart(), left: {'c-food': 4500, 'c-pay': -250});
      final h = await startedApp(tester, sure: sure);
      await h.sync.refresh();
      await tester.pumpAndSettle();

      await openForm(tester);
      expect(find.textContaining('left in'), findsNothing);
      await pickCategory(tester, 'Food');
      expect(find.text('45,00$nbsp€ left in Food'), findsOneWidget);

      // A category whose budget is used up: over budget, with the amount.
      await scrollTo(tester, find.text('Food'));
      await tester.tap(find.text('Food').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salary'));
      await tester.pumpAndSettle();
      expect(find.text('2,50$nbsp€ over budget in Salary'), findsOneWidget);

      // A category with no line shows no budget text.
      await scrollTo(tester, find.text('Salary'));
      await tester.tap(find.text('Salary').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bread'));
      await tester.pumpAndSettle();
      // Bread has no line of its own: its parent's line is used.
      expect(find.text('45,00$nbsp€ left in Food'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('without any budget the form looks as before', (tester) async {
      await startedApp(tester);
      await openForm(tester);
      await pickCategory(tester, 'Food');
      expect(find.textContaining('left in'), findsNothing);
      expect(find.textContaining('over budget'), findsNothing);
      await finish(tester);
    });
  });

  group('issue #36: quick category chips', () {
    testWidgets('a used category shows as a chip; one tap picks it', (
      tester,
    ) async {
      await startedApp(tester);
      await openForm(tester);
      // Nothing used yet: no chips.
      expect(find.widgetWithText(ChoiceChip, 'Food'), findsNothing);
      await typeAmount(tester, '3');
      await pickCategory(tester, 'Food');
      await save(tester);
      await tester.pumpAndSettle();

      await openForm(tester);
      expect(find.widgetWithText(ChoiceChip, 'Food'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Food'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Food'))
            .selected,
        isTrue,
      );
      await finish(tester);
    });
  });

  group('M3 step 1: add an expense of 12,50 € to account A', () {
    testWidgets('type it, save it: it reaches the server with the right data', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      final sure = harness.sure;
      sure.requests.clear();

      await openForm(tester);
      expect(find.text('New transaction'), findsOneWidget); // the form's title
      await typeAmount(tester, '12,50');
      await pickCategory(tester, 'Food');
      await tester.enterText(
        find.widgetWithText(TextField, 'Description (optional)'),
        'Bread',
      );
      await save(tester);

      // The form closed, the home screen shows the result.
      expect(find.text('Amount'), findsNothing);
      expect(find.text('Saved and sent to Sure ✓'), findsOneWidget);

      final body = sure.createdBodies.single;
      expect(body['account_id'], 'a1', reason: 'the first account');
      expect(body['amount'], '12.50');
      expect(body['currency'], 'EUR');
      expect(body['nature'], 'expense');
      expect(body['category_id'], 'c-food');
      expect(body['name'], 'Bread');
      expect(body['external_id'], isNotEmpty);
      expect(body['source'], 'sure_companion');
      final today = DateTime.now();
      expect(
        body['date'],
        isoDate(DateTime(today.year, today.month, today.day)),
      );

      // Nothing is waiting any more.
      expect(find.textContaining('waiting to be sent to Sure'), findsNothing);
      await finish(tester);
    });

    testWidgets('an empty note uses the category name as the description', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await openForm(tester);
      await typeAmount(tester, '3');
      await pickCategory(tester, 'Food');
      await save(tester);
      expect(harness.sure.createdBodies.single['name'], 'Food');
      expect(harness.sure.createdBodies.single['amount'], '3.00');
      await finish(tester);
    });

    testWidgets('subcategories show their parent', (tester) async {
      final harness = await startedApp(tester);
      await openForm(tester);
      await typeAmount(tester, '2,20');
      // In the picker the subcategory sits under its parent (M6); the form
      // then shows both names.
      await pickCategory(tester, 'Bread');
      expect(find.text('Food › Bread'), findsOneWidget);
      await save(tester);
      expect(harness.sure.createdBodies.single['category_id'], 'c-bread');
      await finish(tester);
    });
  });

  testWidgets('M3 step 2: an income is sent as income', (tester) async {
    final harness = await startedApp(tester);
    await openForm(tester);
    await tester.tap(find.text('Income'));
    await tester.pump();
    await typeAmount(tester, '1500');
    await pickCategory(tester, 'Salary');
    await save(tester);
    expect(harness.sure.createdBodies.single['nature'], 'income');
    expect(harness.sure.createdBodies.single['amount'], '1500.00');
    expect(harness.sure.transactions.single['classification'], 'income');
    await finish(tester);
  });

  group('M3 step 3: dates', () {
    testWidgets('"Yesterday" sends yesterday', (tester) async {
      final harness = await startedApp(tester);
      await openForm(tester);
      await tester.tap(find.text('Yesterday'));
      await tester.pump();
      await typeAmount(tester, '5');
      await pickCategory(tester, 'Food');
      await save(tester);
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      expect(harness.sure.createdBodies.single['date'], isoDate(yesterday));
      await finish(tester);
    });

    testWidgets('the date picker opens, and OK keeps the date', (tester) async {
      final harness = await startedApp(tester);
      await openForm(tester);
      // The date button shows the family's format (German: dd.mm.yyyy).
      final now = DateTime.now();
      String two(int n) => n.toString().padLeft(2, '0');
      final shown = '${two(now.day)}.${two(now.month)}.${now.year}';
      expect(find.text(shown), findsOneWidget);
      await tester.tap(find.byIcon(Icons.calendar_today));
      await tester.pumpAndSettle();
      expect(find.text('OK'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text(shown), findsOneWidget);
      expect(harness.sure.createCalls, isEmpty);
    });
  });

  testWidgets('M3 step 4: after about 10 s the balance on the phone updates', (
    tester,
  ) async {
    final harness = await startedApp(tester);
    await tester.pumpAndSettle();
    expect(find.text('1.234,56$nbsp€'), findsOneWidget);

    await openForm(tester);
    await typeAmount(tester, '12,50');
    await pickCategory(tester, 'Food');
    await save(tester);
    expect(find.text('Saved and sent to Sure ✓'), findsOneWidget);
    expect(
      find.text('1.234,56$nbsp€'),
      findsOneWidget,
      reason: 'still the old balance right after sending',
    );

    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('1.222,06$nbsp€'), findsOneWidget);
    expect(harness.sure.accountsCalls, hasLength(2));
  });

  group('what the form asks for', () {
    testWidgets('an empty amount and no category: errors, nothing saved', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await openForm(tester);
      await save(tester);
      expect(find.text('Enter an amount.'), findsOneWidget);
      expect(find.text('Choose a category.'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget, reason: 'the form stays');
      expect(await harness.env.entries.countNotSynced(), 0);
      expect(harness.sure.createCalls, isEmpty);
    });

    testWidgets('zero, too many decimals and letters are refused', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await openForm(tester);
      await pickCategory(tester, 'Food');

      await typeAmount(tester, '0');
      await save(tester);
      expect(find.text('The amount must be more than zero.'), findsOneWidget);

      await typeAmount(tester, '12,505');
      await tester.pump();
      expect(find.text('EUR has 2 decimals.'), findsOneWidget);

      // The keypad filter drops letters, so only digits, comma and dot remain.
      await typeAmount(tester, '1a2');
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Amount'))
            .controller!
            .text,
        '12',
      );
      expect(harness.sure.createCalls, isEmpty);
    });

    testWidgets('a thousands separator is refused, not guessed', (
      tester,
    ) async {
      await startedApp(tester);
      await openForm(tester);
      await typeAmount(tester, '1.234,56');
      await save(tester);
      expect(find.textContaining('at most one comma or dot'), findsOneWidget);
    });

    testWidgets('no accounts chosen: asks to choose them first', (
      tester,
    ) async {
      await startedApp(tester, chooseAccounts: false);
      await openForm(tester);
      expect(find.text('Choose your accounts first'), findsOneWidget);
      await tester.tap(find.text('Choose accounts'));
      await tester.pumpAndSettle();
      expect(find.text('Your accounts'), findsOneWidget);
    });

    testWidgets('no categories downloaded: says so and cannot save', (
      tester,
    ) async {
      final sure = serverWithAccountsAndCategories()..categories.clear();
      final harness = await startedApp(tester, sure: sure);
      await openForm(tester);
      expect(find.text('No categories downloaded yet'), findsOneWidget);
      await typeAmount(tester, '5');
      await save(tester);
      expect(harness.sure.createCalls, isEmpty);
      expect(await harness.env.entries.countNotSynced(), 0);
    });
  });

  group('which account', () {
    testWidgets('tapping an account on the home screen starts its entry', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await tester.tap(find.text('Test Savings'));
      await tester.pumpAndSettle();
      expect(find.text('Amount'), findsOneWidget);
      await typeAmount(tester, '4');
      await pickCategory(tester, 'Food');
      await save(tester);
      expect(harness.sure.createdBodies.single['account_id'], 'a2');
      await finish(tester);
    });

    testWidgets('the last used account is preselected next time', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await tester.tap(find.text('Test Savings'));
      await tester.pumpAndSettle();
      await typeAmount(tester, '4');
      await pickCategory(tester, 'Food');
      await save(tester);
      await tester.pumpAndSettle();

      await openForm(tester); // the big + button, no account tapped
      await typeAmount(tester, '6');
      await pickCategory(tester, 'Food');
      await save(tester);
      expect(harness.sure.createdBodies.map((b) => b['account_id']), [
        'a2',
        'a2',
      ]);
      await finish(tester);
    });

    testWidgets('changing the account in the form is respected', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await openForm(tester);
      await tester.tap(find.text('Test Wallet').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Savings').last);
      await tester.pumpAndSettle();
      await typeAmount(tester, '8');
      await pickCategory(tester, 'Food');
      await save(tester);
      expect(harness.sure.createdBodies.single['account_id'], 'a2');
      await finish(tester);
    });
  });

  group('saved first, then sent', () {
    testWidgets('while Sure has not answered, the entry is already saved', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      final gate = harness.sure.gateCreate = Completer<void>();

      await openForm(tester);
      await typeAmount(tester, '12,50');
      await pickCategory(tester, 'Food');
      await save(tester);

      expect(
        find.text('Saved on this phone. Sending to Sure…'),
        findsOneWidget,
      );
      final waiting = await harness.env.entries.loadNotSynced();
      expect(waiting.single.amountCents, 1250);
      expect(waiting.single.syncState, SyncState.pendingCreate);
      await ensureStatusCardOpen(tester);
      expect(
        find.textContaining('1 transaction is waiting to be sent to Sure'),
        findsOneWidget,
      );

      gate.complete();
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Saved and sent to Sure ✓'), findsOneWidget);
      expect(find.textContaining('waiting to be sent to Sure'), findsNothing);
      await finish(tester);
    });

    testWidgets('offline: saved on the phone and counted on the home screen', (
      tester,
    ) async {
      final harness = await startedApp(tester, offlineAtStart: true);
      await openForm(tester);
      await typeAmount(tester, '12,50');
      await pickCategory(tester, 'Food');
      await save(tester);

      expect(
        find.text(
          'Saved on this phone. The server is not reachable, so it was not sent.',
        ),
        findsOneWidget,
      );
      expect(harness.sure.createCalls, isEmpty);
      await ensureStatusCardOpen(tester);
      expect(
        find.textContaining('1 transaction is waiting to be sent to Sure'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(await harness.env.entries.countNotSynced(), 1);
      // The app goes to the background: no retry timer is left (plan 6.3).
      harness.sync.appPaused();
    });

    testWidgets('Sure rejects the entry: kept, with its code', (tester) async {
      final harness = await startedApp(tester);
      harness.sure.removeCategory('c-food'); // deleted in the web app
      await openForm(tester);
      await typeAmount(tester, '12,50');
      await pickCategory(tester, 'Food');
      await save(tester);
      expect(
        find.textContaining('Sure rejected it (validation_failed)'),
        findsOneWidget,
      );
      final waiting = await harness.env.entries.loadNotSynced();
      expect(waiting.single.syncState, SyncState.needsAttention);
      await finish(tester);
    });
  });

  group('small screen, largest text', () {
    testWidgets('home with the new button, and the form, do not overflow', (
      tester,
    ) async {
      await startedApp(tester, size: const Size(360, 640), textScale: 1.6);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Save'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
