// Steps of the entry form, shared by the screen tests (M3 and M4).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';
import 'fake_sure.dart';
import 'memory_secret_store.dart';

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
  DateTime Function()? clock,
  Size size = const Size(400, 1200),
  double textScale = 1,
  bool chooseAccounts = true,
  bool offlineAtStart = false,
}) async {
  final harness = AppHarness(
    sure: sure ?? serverWithAccountsAndCategories(),
    store: MemorySecretStore(setUpStorage()),
    clock: clock,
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

/// Scrolls the form until [finder] is built (a small screen shows only a part
/// of it).
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isNotEmpty) return;
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
}

Future<void> pickCategory(WidgetTester tester, String label) async {
  await scrollTo(tester, find.text('Choose a category'));
  await tester.ensureVisible(find.text('Choose a category'));
  await tester.tap(find.text('Choose a category'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Taps Save and lets the send finish, but keeps the snack bar on screen
/// (`pumpAndSettle` would wait until it has gone away again).
Future<void> save(WidgetTester tester) async {
  await scrollTo(tester, find.text('Save'));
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
