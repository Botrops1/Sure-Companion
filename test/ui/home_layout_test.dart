// Issue #29 (new main screen), as automated widget tests with a fake server,
// not the real one: the status line, the order of the sections, one card per
// currency, and the colours in the history.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/transfer.dart';
import 'package:sure_companion/app/sure_tokens.dart';
import 'package:sure_companion/app/theme.dart';
import 'package:sure_companion/ui/widgets/category_avatar.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';

AppHarness? _current;

void uiTest(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    _current?.sync.appPaused();
    await finish(tester);
  });
}

void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 11, 13, 9, 15));

  Future<AppHarness> openApp(
    WidgetTester tester, {
    FakeSure? sure,
    bool chooseAccounts = true,
    bool offline = false,
    Size size = const Size(400, 1400),
  }) async {
    final h = await startedApp(
      tester,
      sure: sure,
      clock: () => now,
      chooseAccounts: chooseAccounts,
      offlineAtStart: offline,
      size: size,
    );
    _current = h;
    return h;
  }

  Color amountColorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color!;

  String money(String amount) => '$amount$nbsp€';

  group('the one status line at the top', () {
    uiTest('says Online and when it was checked; the card opens on a tap and '
        'has the time of the balances', (tester) async {
      await openApp(tester);
      // All fine: the quiet line, "Online · <time>" (issue #87, U12).
      expect(find.textContaining('Online · '), findsOneWidget);
      // The long card is not on the main screen any more.
      expect(find.text('Check again'), findsNothing);
      expect(find.textContaining('Balances updated'), findsNothing);

      await openStatusCard(tester);
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Family: Test Family'), findsOneWidget);
      expect(find.textContaining('Last checked at'), findsOneWidget);
      expect(find.textContaining('Balances updated'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);

      await closeStatusCard(tester);
      expect(find.text('Check again'), findsNothing);
    });

    uiTest('says Offline when the server cannot be reached', (tester) async {
      await openApp(tester, offline: true);
      // Folded in the header: the short form (issue #106).
      expect(find.textContaining('Offline · '), findsOneWidget);
      expect(find.textContaining('Online'), findsNothing);
      // Open: the long form is the box's first line.
      await openStatusCard(tester);
      expect(find.textContaining('Offline, updated'), findsOneWidget);
    });

    uiTest('issue #106: the folded status sits in the header between the app '
        'name and the gear; open, it is the first card, above the stats card', (
      tester,
    ) async {
      await openApp(tester);
      final line = find.byKey(const Key('status-line'));
      expect(
        find.descendant(of: find.byType(AppBar), matching: line),
        findsOneWidget,
      );
      final name = tester.getRect(find.text('Sure Companion'));
      final gear = tester.getRect(find.byIcon(Icons.settings_outlined));
      final chip = tester.getRect(line);
      expect(chip.left, greaterThanOrEqualTo(name.right));
      expect(chip.right, lessThanOrEqualTo(gear.left));

      await openStatusCard(tester);
      final box = tester.getTopLeft(find.byKey(const Key('status-box'))).dy;
      final stats = tester.getTopLeft(find.byKey(const Key('stats-card'))).dy;
      expect(box, lessThan(stats));
      // A tap on the box's first line folds it again.
      await tester.tap(find.byKey(const Key('status-box-line')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('status-box')), findsNothing);
    });

    uiTest('a problem is not hidden behind "Online": a rejected key shows in '
        'the line itself', (tester) async {
      final h = await openApp(tester);
      h.sure.validKeys.clear();
      await h.controller.checkConnection(force: true);
      await tester.pumpAndSettle();
      // Short in the header, the full title in the box.
      expect(find.text('Key problem'), findsOneWidget);
      expect(find.textContaining('Online'), findsNothing);
      await openStatusCard(tester);
      expect(find.text('Your key no longer works'), findsWidgets);
    });

    uiTest('"Check again" on the card checks the connection', (tester) async {
      final h = await openApp(tester);
      await openStatusCard(tester);
      h.sure.requests.clear();
      await tester.tap(find.text('Check again'));
      await tester.pumpAndSettle();
      expect(h.sure.requests, isNotEmpty);
    });
  });

  group('the largest text on a small phone', () {
    uiTest('the status line, the card and the history rows do not overflow', (
      tester,
    ) async {
      final h = await startedApp(
        tester,
        clock: () => now,
        size: const Size(320, 640),
        textScale: 2,
      );
      _current = h;
      await h.env.entries.createLocal(
        EntryDraft(
          type: EntryType.expense,
          accountId: 'a1',
          currency: 'EUR',
          amountCents: 1250,
          date: '2026-11-13',
          categoryId: 'c-food',
          name: 'A rather long description of a purchase',
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'home');

      await openStatusCard(tester);
      expect(tester.takeException(), isNull, reason: 'status card');
      expect(find.text('Check again'), findsOneWidget);
      await closeStatusCard(tester);

      await openHistoryFromHome(tester);
      expect(tester.takeException(), isNull, reason: 'history');
    });
  });

  group('the order of the main screen', () {
    uiTest('status, shortcuts, accounts, then the transaction history at the '
        'bottom', (tester) async {
      await openApp(tester);
      double top(Finder f) => tester.getTopLeft(f).dy;
      final status = top(find.byKey(const Key('status-line')));
      final stats = top(find.byKey(const Key('stats-card')));
      final shortcuts = top(find.text('Shortcuts'));
      expect(status, lessThan(stats));
      expect(stats, lessThan(shortcuts), reason: 'issue #106');
      final accounts = top(find.text('Accounts'));
      final history = top(find.text('Recent transactions'));
      expect(status, lessThan(shortcuts));
      expect(shortcuts, lessThan(accounts));
      expect(accounts, lessThan(history));
      // The old name is gone and nothing says "updated" at the bottom.
      expect(find.text('History'), findsNothing);
      expect(find.textContaining('Balances updated'), findsNothing);
    });
  });

  group('accounts grouped by currency', () {
    uiTest('one card per currency, with its accounts and its total '
        '(only when it has more than one account)', (tester) async {
      final sure = serverWithAccountsAndCategories()
        ..setAccount('u1', 'Test Dollars', cents: 1000, currency: 'USD');
      final h = await openApp(tester, sure: sure, chooseAccounts: false);
      // The dollar account sits between the two euro accounts.
      for (final id in ['a1', 'u1', 'a2']) {
        await h.env.accounts.setSelected(id, true);
      }
      await tester.pumpAndSettle();

      final euroCard = find.ancestor(
        of: find.text('Test Wallet'),
        matching: find.byType(Card),
      );
      expect(euroCard, findsOneWidget);
      expect(
        find.descendant(of: euroCard, matching: find.text('Test Savings')),
        findsOneWidget,
        reason: 'both euro accounts are in one card',
      );
      expect(
        find.descendant(of: euroCard, matching: find.text('Total')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: euroCard, matching: find.text('1.284,56$nbsp€')),
        findsOneWidget,
        reason: '1.234,56 + 50,00',
      );
      expect(
        find.descendant(of: euroCard, matching: find.text('Test Dollars')),
        findsNothing,
      );

      final dollarCard = find.ancestor(
        of: find.text('Test Dollars'),
        matching: find.byType(Card),
      );
      // One account only: no total that repeats its balance (issue #86, U14).
      expect(
        find.descendant(of: dollarCard, matching: find.text('Total')),
        findsNothing,
      );
      expect(find.text('Total'), findsOneWidget);
    });
  });

  group('colours in the transaction history', () {
    EntryDraft draft(EntryType type, int cents, String name) => EntryDraft(
      type: type,
      accountId: 'a1',
      currency: 'EUR',
      amountCents: cents,
      date: '2026-11-13',
      categoryId: 'c-food',
      name: name,
    );

    uiTest('expense in the text colour, income green, transfer blue; the category shows '
        'with its colour and icon', (tester) async {
      final sure = serverWithAccountsAndCategories()
        ..setCategory(
          'c-food',
          'Food',
          color: '#e99537',
          icon: 'shopping-cart',
        );
      final h = await openApp(tester, sure: sure);
      await h.env.entries.createLocal(draft(EntryType.expense, 1250, 'Bread'));
      await h.env.entries.createLocal(draft(EntryType.income, 7700, 'Pay'));
      await h.env.entries.createTransferLocal(
        TransferDraft(
          fromAccountId: 'a1',
          toAccountId: 'a2',
          currency: 'EUR',
          amountCents: 5000,
          date: '2026-11-13',
          outName: 'Transfer to Test Savings',
          inName: 'Transfer from Test Wallet',
        ),
      );
      await h.sync.syncNow();
      await tester.pumpAndSettle();

      await openHistoryFromHome(tester);

      // Sure's colours (issue #101): its text colour, green and blue.
      expect(
        amountColorOf(tester, '-12,50$nbsp€'),
        SureTokens.dark.textPrimary,
      );
      expect(amountColorOf(tester, money('77,00')), SureTokens.dark.success);
      expect(amountColorOf(tester, money('50,00')), SureTokens.dark.info);

      // A category tile with Sure's colour and its icon, in front of each
      // entry (two entries have the category; the transfer has its own tile).
      final avatars = find.byType(CategoryAvatar);
      expect(avatars, findsNWidgets(2));
      final avatar = tester.widget<CategoryAvatar>(avatars.first);
      expect(avatar.category.color, '#e99537');
      expect(
        tester
            .widget<Container>(
              find
                  .descendant(
                    of: avatars.first,
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .decoration,
        isA<BoxDecoration>().having(
          (d) => d.color,
          'colour',
          categoryTint(
            const Color(0xFFE99537),
            buildTheme(Brightness.dark).colorScheme,
          ),
        ),
      );
      expect(
        find.descendant(of: avatars.first, matching: find.byType(Icon)),
        findsOneWidget,
      );
      // The name is still written out for a screen reader.
      expect(find.text('Test Wallet · Food'), findsNWidgets(2));
    });
  });
}
