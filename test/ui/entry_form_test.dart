// M3 test steps, as automated widget tests (with a fake server, not the real
// one).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';

import '../support/app_harness.dart';
import '../support/fake_sure.dart';
import '../support/memory_secret_store.dart';

const nbsp = '\u00A0';

FakeSure serverWithAccountsAndCategories() => FakeSure()
  ..upHosts.add('sure.example.ts.net')
  ..setAccount('a1', 'Test Wallet', cents: 123456)
  ..setAccount('a2', 'Test Savings', cents: 5000)
  ..setCategory('c-food', 'Food')
  ..setCategory('c-bread', 'Bread', parentId: 'c-food', parentName: 'Food')
  ..setCategory('c-pay', 'Salary');

Future<AppHarness> startedApp(
  WidgetTester tester, {
  FakeSure? sure,
  Size size = const Size(400, 1200),
  double textScale = 1,
  bool chooseAccounts = true,
  bool offlineAtStart = false,
}) async {
  final harness = AppHarness(
    sure: sure ?? serverWithAccountsAndCategories(),
    store: MemorySecretStore(setUpStorage()),
  );
  harness.env.balanceRefreshDelay = const Duration(seconds: 10);
  // Accounts and categories are downloaded by a first start; the choice of
  // accounts is the user's (M2).
  await harness.start(tester, size: size, textScale: textScale);
  if (chooseAccounts) {
    await harness.env.accounts.setSelected('a1', true);
    await harness.env.accounts.setSelected('a2', true);
    await tester.pumpAndSettle();
  }
  if (offlineAtStart) {
    harness.sure.upHosts.clear();
    await harness.controller.checkConnection(force: true);
    await tester.pumpAndSettle();
  }
  return harness;
}

Future<void> openForm(WidgetTester tester) async {
  await tester.tap(find.byTooltip('New entry'));
  await tester.pumpAndSettle();
}

Future<void> typeAmount(WidgetTester tester, String text) async {
  await tester.enterText(find.widgetWithText(TextField, 'Amount'), text);
  await tester.pump();
}

Future<void> pickCategory(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text('Choose a category'));
  await tester.tap(find.text('Choose a category'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Taps Save and lets the send finish, but keeps the snack bar on screen
/// (`pumpAndSettle` would wait until it has gone away again).
Future<void> save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Save'));
  await tester.tap(find.text('Save'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400)); // the form closes
}

/// Ends a test: the snack bar goes away and the delayed balance refresh (10 s
/// after a send) has run, so no timer is left over.
Future<void> finish(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 15));
  await tester.pumpAndSettle();
}

void main() {
  group('M3 step 1: add an expense of 12,50 € to account A', () {
    testWidgets('type it, save it: it reaches the server with the right data', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      final sure = harness.sure;
      sure.requests.clear();

      await openForm(tester);
      expect(find.text('New entry'), findsOneWidget); // the form's title
      await typeAmount(tester, '12,50');
      await pickCategory(tester, 'Food');
      await tester.enterText(
        find.widgetWithText(TextField, 'Note (optional)'),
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
      expect(
        find.textContaining('saved on this phone but not sent'),
        findsNothing,
      );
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
      await pickCategory(tester, 'Food › Bread');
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
    expect(find.text('1.234,56${nbsp}€'), findsOneWidget);

    await openForm(tester);
    await typeAmount(tester, '12,50');
    await pickCategory(tester, 'Food');
    await save(tester);
    expect(find.text('Saved and sent to Sure ✓'), findsOneWidget);
    expect(
      find.text('1.234,56${nbsp}€'),
      findsOneWidget,
      reason: 'still the old balance right after sending',
    );

    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('1.222,06${nbsp}€'), findsOneWidget);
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
      expect(find.text('Shown on the home screen'), findsOneWidget);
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
      expect(
        find.textContaining('1 entry is saved on this phone but not sent'),
        findsOneWidget,
      );

      gate.complete();
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Saved and sent to Sure ✓'), findsOneWidget);
      expect(
        find.textContaining('saved on this phone but not sent'),
        findsNothing,
      );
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
      expect(
        find.textContaining('1 entry is saved on this phone but not sent'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(await harness.env.entries.countNotSynced(), 1);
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
      await tester.tap(find.byTooltip('New entry'));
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
