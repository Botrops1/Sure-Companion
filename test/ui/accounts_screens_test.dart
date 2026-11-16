// M2 test steps, as automated widget tests (with fakes, not the real server).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/db/database_holder.dart';
import 'package:sure_companion/data/db/database_opener.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';
import '../support/memory_secret_store.dart';
import '../support/test_database.dart';

const nbsp = ' ';

FakeSure serverWithAccounts() => FakeSure()
  ..upHosts.add('sure.example.ts.net')
  ..setAccount('a1', 'Test Wallet', cents: 123456)
  ..setAccount('a2', 'Test Savings', cents: 5000)
  ..setAccount('a3', 'Test Cash Box', type: 'other_asset', cents: 1250)
  ..setAccount('d1', 'Test Depot', type: 'investment', cents: 99999900)
  ..setAccount('c1', 'Test Card', type: 'credit_card', cents: 4200)
  ..setAccount('l1', 'Test Loan', type: 'loan', cents: 700000)
  ..setAccount('k1', 'Test Coins', type: 'crypto', cents: 300);

Future<AppHarness> startedApp(
  WidgetTester tester, {
  FakeSure? sure,
  DateTime Function()? clock,
  Size size = const Size(400, 1200),
  double textScale = 1,
}) async {
  final harness = AppHarness(
    sure: sure ?? serverWithAccounts(),
    store: MemorySecretStore(setUpStorage()),
    clock: clock,
  );
  await harness.start(tester, size: size, textScale: textScale);
  return harness;
}

Future<void> openChooser(WidgetTester tester) async {
  await tester.tap(find.text('Choose accounts'));
  await tester.pumpAndSettle();
}

Future<void> goBack(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

/// Presses [from] and moves the finger in small steps, then lets go.
Future<void> dragBy(WidgetTester tester, Finder from, Offset total) async {
  final gesture = await tester.startGesture(tester.getCenter(from));
  await tester.pump();
  const steps = 12;
  for (var i = 0; i < steps; i++) {
    await gesture.moveBy(total / steps.toDouble());
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

/// Names of the accounts in the "Shown on the home screen" list, top to bottom.
List<String> shownOnSetup(WidgetTester tester) {
  final reorderable = find.byType(ReorderableListView);
  if (reorderable.evaluate().isEmpty) return [];
  return [
    for (final tile in tester.widgetList<ListTile>(
      find.descendant(of: reorderable, matching: find.byType(ListTile)),
    ))
      (tile.title! as Text).data!,
  ];
}

void main() {
  group('M2 step 1: pick accounts and order them', () {
    testWidgets('first time: nothing is preselected', (tester) async {
      await startedApp(tester);
      expect(find.text('No accounts chosen yet'), findsOneWidget);
      expect(find.text('Test Wallet'), findsNothing);
    });

    testWidgets('pick three, drag one to the top, see them on home', (
      tester,
    ) async {
      await startedApp(tester);
      await openChooser(tester);

      expect(find.text('Shown on the home screen'), findsOneWidget);
      expect(
        find.text('None yet. Tap an account below to show it.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Test Wallet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Savings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Cash Box'));
      await tester.pumpAndSettle();
      expect(shownOnSetup(tester), [
        'Test Wallet',
        'Test Savings',
        'Test Cash Box',
      ]);

      // Drag the last one to the top by its handle, in small steps like a
      // finger does.
      final handles = find.byIcon(Icons.drag_handle);
      expect(handles, findsNWidgets(3));
      await dragBy(tester, handles.at(2), const Offset(0, -240));
      expect(shownOnSetup(tester), [
        'Test Cash Box',
        'Test Wallet',
        'Test Savings',
      ]);

      await goBack(tester);
      final tops = [
        for (final name in ['Test Cash Box', 'Test Wallet', 'Test Savings'])
          tester.getTopLeft(find.text(name)).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()), reason: 'in that order');
    });

    testWidgets('the order and the choice survive restarting the app', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await openChooser(tester);
      await tester.tap(find.text('Test Savings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Wallet'));
      await tester.pumpAndSettle();
      await goBack(tester);

      await harness.start(tester); // a new start on the same phone
      final savings = tester.getTopLeft(find.text('Test Savings')).dy;
      final wallet = tester.getTopLeft(find.text('Test Wallet')).dy;
      expect(savings, lessThan(wallet));
    });

    testWidgets('hide an account: it goes back to the other list', (
      tester,
    ) async {
      await startedApp(tester);
      await openChooser(tester);
      await tester.tap(find.text('Test Wallet'));
      await tester.pumpAndSettle();
      expect(shownOnSetup(tester), ['Test Wallet']);

      await tester.tap(find.byTooltip('Hide Test Wallet from the home screen'));
      await tester.pumpAndSettle();
      expect(shownOnSetup(tester), isEmpty);
      expect(find.text('Test Wallet'), findsOneWidget, reason: 'listed below');
      await goBack(tester);
      expect(find.text('No accounts chosen yet'), findsOneWidget);
    });
  });

  group('M2 step 5: investment accounts are not offered', () {
    testWidgets('investment, crypto and loan are not listed; credit cards are', (
      tester,
    ) async {
      await startedApp(tester);
      await openChooser(tester);
      for (final hidden in [
        'Test Depot',
        'Test Coins',
        'Test Loan',
      ]) {
        expect(find.text(hidden), findsNothing, reason: hidden);
      }
      for (final offered in ['Test Wallet', 'Test Savings', 'Test Cash Box', 'Test Card']) {
        expect(find.text(offered), findsOneWidget, reason: offered);
      }
      expect(
        find.text(
          'Investment, crypto, loan and other liability accounts are not offered.',
        ),
        findsOneWidget,
      );
    });
  });

  group('M2 step 2: balances in German format', () {
    testWidgets('amounts like 1.234,56 € and a total per currency', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await harness.accountsRepo.setSelected('a1', true);
      await harness.accountsRepo.setSelected('a2', true);
      await tester.pumpAndSettle();

      expect(find.text('1.234,56$nbsp€'), findsOneWidget);
      expect(find.text('50,00$nbsp€'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('1.284,56$nbsp€'), findsOneWidget);
    });

    testWidgets('two currencies give two total lines', (tester) async {
      final sure = serverWithAccounts()
        ..setAccount('u1', 'Test Dollars', cents: 1000, currency: 'USD');
      final harness = await startedApp(tester, sure: sure);
      for (final id in ['a2', 'u1']) {
        await harness.accountsRepo.setSelected(id, true);
      }
      await tester.pumpAndSettle();
      expect(find.text('Total'), findsNWidgets(2));
      expect(
        find.text('10,00$nbsp\$'),
        findsNWidgets(2),
        reason: 'row + total',
      );
      expect(find.text('50,00$nbsp€'), findsNWidgets(2), reason: 'row + total');
    });

    testWidgets('an English family gets €1,234.56', (tester) async {
      final harness = AppHarness(
        sure: serverWithAccounts(),
        store: MemorySecretStore(setUpStorage()),
      );
      harness.sure.familyLocale = 'en';
      await harness.start(tester);
      await harness.accountsRepo.setSelected('a1', true);
      await tester.pumpAndSettle();
      expect(find.text('€1,234.56'), findsWidgets);
    });
  });

  group('M2 step 3: pull to refresh shows the new value and time', () {
    testWidgets('a changed balance arrives after pulling down', (tester) async {
      var now = DateTime(2026, 11, 13, 9, 5);
      final harness = await startedApp(tester, clock: () => now);
      await harness.accountsRepo.setSelected('a1', true);
      await tester.pumpAndSettle();
      expect(find.text('1.234,56$nbsp€'), findsWidgets);
      // Issue #29: the time of the balances is on the status card, not at
      // the bottom of the home screen.
      expect(find.textContaining('Balances updated'), findsNothing);
      await openStatusCard(tester);
      // formatWhen adds the date unless it is really today, so match the time.
      expect(find.textContaining('9:05 AM'), findsWidgets);
      expect(find.textContaining('Balances updated'), findsOneWidget);
      await closeStatusCard(tester);

      harness.sure.setAccount('a1', 'Test Wallet', cents: 200000);
      now = DateTime(2026, 11, 13, 17, 42);
      await tester.fling(
        find.byType(RefreshIndicator),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('2.000,00$nbsp€'), findsWidgets);
      expect(find.text('1.234,56$nbsp€'), findsNothing);
      await openStatusCard(tester);
      expect(find.textContaining('Balances updated'), findsOneWidget);
      expect(find.textContaining('5:42 PM'), findsWidgets);
    });
  });

  group('M2 step 4: airplane mode, reopen', () {
    testWidgets('same list, old time shown, "Offline" says why', (
      tester,
    ) async {
      var now = DateTime(2026, 11, 12, 14, 32);
      final harness = await startedApp(tester, clock: () => now);
      await harness.accountsRepo.setSelected('a2', true);
      await harness.accountsRepo.setSelected('a1', true);
      await tester.pumpAndSettle();

      harness.sure.upHosts.clear(); // airplane mode
      now = DateTime(2026, 11, 13, 8, 10);
      await harness.start(tester); // close and reopen

      expect(find.textContaining('Offline'), findsOneWidget);
      expect(find.text('50,00$nbsp€'), findsWidgets);
      expect(find.text('1.234,56$nbsp€'), findsWidgets);
      await openStatusCard(tester);
      // Not today: the date comes with the time, so the age is clear. This is
      // the time of the last download, not of the failed check.
      expect(
        find.text('Balances updated Nov 12, 2026 2:32 PM'),
        findsOneWidget,
      );
    });

    testWidgets('never connected and no accounts yet: says so', (tester) async {
      final sure = FakeSure(); // nothing reachable
      await startedApp(tester, sure: sure);
      expect(find.text('No accounts downloaded yet'), findsOneWidget);
      await openStatusCard(tester);
      expect(
        find.text('Balances have not been downloaded yet'),
        findsOneWidget,
      );
    });
  });

  group('empty and odd states', () {
    testWidgets('chooser without accounts offers a download button', (
      tester,
    ) async {
      final sure = FakeSure()..upHosts.add('sure.example.ts.net');
      await startedApp(tester, sure: sure);
      await openChooser(tester);
      expect(find.text('No accounts downloaded yet'), findsOneWidget);

      sure.setAccount('a1', 'Test Wallet', cents: 100);
      await tester.tap(find.text('Download accounts'));
      await tester.pumpAndSettle();
      expect(find.text('Test Wallet'), findsOneWidget);
      expect(find.text('Download accounts'), findsNothing);
    });

    testWidgets(
      'only unsupported accounts: the list stays empty, with the note',
      (tester) async {
        final sure = FakeSure()
          ..upHosts.add('sure.example.ts.net')
          ..setAccount('d1', 'Test Depot', type: 'investment');
        await startedApp(tester, sure: sure);
        await openChooser(tester);
        expect(find.text('Test Depot'), findsNothing);
        expect(find.text('No other accounts to choose from.'), findsOneWidget);
      },
    );

    testWidgets('an account the server no longer lists is flagged', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await harness.accountsRepo.setSelected('a2', true);
      harness.sure.removeAccount('a2');
      await harness.controller.checkConnection(force: true);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Not found on the server any more'),
        findsOneWidget,
      );
      expect(
        find.text('50,00$nbsp€'),
        findsOneWidget,
        reason: 'last known balance, only in the row (not in the total)',
      );

      await openChooser(tester);
      expect(find.text('Not found on the server any more'), findsOneWidget);
      await tester.tap(
        find.byTooltip('Hide Test Savings from the home screen'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Test Savings'),
        findsNothing,
        reason: 'a gone account is not offered again',
      );
    });

    testWidgets('a key problem keeps the old balances on screen', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await harness.accountsRepo.setSelected('a1', true);
      harness.sure.accountsStatus = 401;
      await harness.controller.checkConnection(force: true);
      await tester.pumpAndSettle();
      expect(find.text('Your key no longer works'), findsOneWidget);
      expect(find.text('1.234,56$nbsp€'), findsWidgets);
    });
  });

  group('the database cannot be opened', () {
    testWidgets('error screen, nothing deleted, try again works', (
      tester,
    ) async {
      var failing = true;
      final good = memoryHolder();
      final holder = DatabaseHolder(() async {
        if (failing) throw const DatabaseOpenException();
        return good.get();
      });
      final harness = AppHarness(
        sure: serverWithAccounts(),
        store: MemorySecretStore(setUpStorage()),
        holder: holder,
      );
      await harness.start(tester);

      // The lock setting lives in the same database: unreadable means the app
      // stays locked (it never opens on an error). One "Try again" fixes both.
      expect(find.text('Sure Companion is locked'), findsOneWidget);
      expect(harness.store.values['api_key'], testKey, reason: 'key untouched');

      failing = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text("The app's database cannot be opened"), findsNothing);
      expect(find.textContaining('Online'), findsOneWidget);
      expect(
        find.text('No accounts chosen yet'),
        findsOneWidget,
        reason: 'the accounts list filled itself after the database opened',
      );
    });
  });
}
