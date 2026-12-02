// Steps of the entry form, shared by the screen tests (M3 and M4).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/widget_snapshot.dart';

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
  Brightness phone = Brightness.dark,
  bool chooseAccounts = true,
  bool offlineAtStart = false,
  WidgetLaunchAction? widgetStart,
}) async {
  final harness = AppHarness(
    sure: sure ?? serverWithAccountsAndCategories(),
    store: MemorySecretStore(setUpStorage()),
    clock: clock,
    widgetStart: widgetStart,
  );
  harness.env.balanceRefreshDelay = const Duration(seconds: 10);
  // Accounts and categories are downloaded by a first start; the choice of
  // accounts is the user's (M2).
  await harness.start(tester, size: size, textScale: textScale, phone: phone);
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
  await tester.tap(find.byType(FloatingActionButton));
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
  await tester.scrollUntilVisible(finder, 200, scrollable: _topScrollable());
}

/// Drags the form until [finder] can really be tapped. `ensureVisible` is not
/// enough on a small screen with large text: the form is long and a button that
/// is already built can still lie just below the screen.
Future<void> scrollIntoReach(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 30; i++) {
    if (finder.hitTestable().evaluate().isNotEmpty) return;
    await tester.drag(_topScrollable(), const Offset(0, -120));
    // Let the list come to rest: a tap on a list that still moves only stops it.
    await tester.pumpAndSettle();
  }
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
  await scrollIntoReach(tester, find.text('Save'));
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

/// Taps the status line; the list may be scrolled (for example after coming
/// back from another screen), so the line is brought into view first.
Future<void> _tapStatusLine(WidgetTester tester) async {
  final line = find.byKey(const Key('status-line'));
  await tester.ensureVisible(line);
  await tester.pumpAndSettle();
  await tester.tap(line);
}

/// Opens the full status card by tapping the one line at the top of home
/// (issues #29 and #41).
Future<void> openStatusCard(WidgetTester tester) async {
  await _tapStatusLine(tester);
  await tester.pumpAndSettle();
}

/// Opens the status card unless it is open already (issue #46: the sentences
/// about waiting entries and entries that need the user are inside it).
Future<void> ensureStatusCardOpen(WidgetTester tester) async {
  if (find.byKey(const Key('status-box')).evaluate().isEmpty) {
    await openStatusCard(tester);
  }
}

/// Closes the status card again with another tap on the status line (issue
/// #41: the card opens in place, not in a sheet).
Future<void> closeStatusCard(WidgetTester tester) async {
  await _tapStatusLine(tester);
  await tester.pumpAndSettle();
}

/// Opens the waiting-and-problems screen from home. "Show list" is inside the
/// status box (issue #46: the separate red card is gone), so the box is opened
/// first when it is folded.
Future<void> openWaitingList(WidgetTester tester) async {
  await ensureStatusCardOpen(tester);
  // Scroll it to the upper third, clear of the big "+" on a small screen.
  await Scrollable.ensureVisible(
    tester.element(find.text('Show list')),
    alignment: 0.3,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Show list'));
  await tester.pumpAndSettle(const Duration(seconds: 1));
}

/// Scrolls the home screen to "See all" of the recent entries (issue #88; it was
/// the "Transaction history" card, now at the
/// bottom, issue #29), moves it clear of the big "+" button and taps it.
Future<void> openHistoryFromHome(WidgetTester tester) async {
  final card = find.text('See all');
  await tester.scrollUntilVisible(
    card,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  // The "+" button floats over the bottom corner: pull the card up past it.
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
}

/// The list of the screen on top. The screens below it (home, under the form)
/// stay in the tree, so the first [Scrollable] can be theirs; only the top
/// one can be touched. Text fields scroll sideways, so only vertical ones.
Finder _topScrollable() => find
    .byWidgetPredicate(
      (w) =>
          w is Scrollable &&
          axisDirectionToAxis(w.axisDirection) == Axis.vertical,
    )
    .hitTestable()
    .first;
