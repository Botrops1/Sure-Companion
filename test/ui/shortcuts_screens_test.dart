// M8 test steps, as automated widget tests (with a fake server, not the real
// one): make a shortcut, use it from the home screen, and what happens when the
// server deletes something the shortcut points at.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sure_companion/domain/money.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/shortcut.dart';

import 'package:sure_companion/ui/widgets/category_avatar.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';

FakeSure m8Server() => FakeSure()
  ..upHosts.add('sure.example.ts.net')
  ..setAccount('a1', 'Test Wallet', cents: 123456)
  ..setAccount('a2', 'Test Savings', cents: 5000)
  ..setAccount('a3', 'Test Dollars', cents: 700, currency: 'USD')
  ..setCategory('c-food', 'Food', color: '#e99537', icon: 'cake')
  ..setCategory('c-fun', 'Fun', color: '#6471eb', icon: 'gamepad-2')
  ..setCategory('c-pay', 'Salary')
  ..setTag('t-trip', 'Trip')
  ..setTag('t-gift', 'Gift')
  ..setMerchant('m-bakery', 'Bäckerei Müller')
  ..setMerchant('m-shop', 'Test Shop');

void main() {
  late DateTime now;
  AppHarness? current;
  setUp(() => now = DateTime(2026, 11, 13, 9, 15));

  Future<AppHarness> openApp(WidgetTester tester, {FakeSure? sure}) async {
    final h = await startedApp(
      tester,
      sure: sure ?? m8Server(),
      clock: () => now,
      size: const Size(400, 1400),
    );
    current = h;
    return h;
  }

  void m8Test(String name, Future<void> Function(WidgetTester tester) body) {
    testWidgets(name, (tester) async {
      await body(tester);
      current?.sync.appPaused();
      await finish(tester);
    });
  }

  Finder chip(String label) => find.widgetWithText(ActionChip, label);

  ShortcutDraft bakery({
    String? accountId = 'a1',
    String? categoryId = 'c-food',
    String? merchantId = 'm-bakery',
    String? note = 'Bread',
    List<String> tagIds = const [],
  }) => ShortcutDraft(
    label: 'Bakery',
    type: EntryType.expense,
    accountId: accountId,
    categoryId: categoryId,
    merchantId: merchantId,
    note: note,
    tagIds: tagIds,
  );

  /// The server deletes [body]'s thing; the phone downloads the lists again
  /// (what the next connection check does once the lists are 24 hours old).
  Future<void> serverChanged(
    WidgetTester tester,
    AppHarness h,
    void Function() body,
  ) async {
    body();
    await h.controller.checkConnection(force: true, refreshLookups: true);
    await tester.pumpAndSettle();
  }

  group('M8 step 1: create a shortcut', () {
    m8Test('"Bakery" with account, merchant, category and note is made on the '
        'Shortcuts screen and shows as a button on home', (tester) async {
      final h = await openApp(tester);
      // Nothing yet: the home screen says what a shortcut is.
      expect(find.text('Shortcuts'), findsOneWidget);
      expect(find.textContaining('A shortcut is a button'), findsOneWidget);

      await tester.tap(find.text('Create a shortcut'));
      await tester.pumpAndSettle();
      expect(find.text('You have no shortcuts yet.'), findsOneWidget);
      await tester.tap(find.text('New shortcut'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Name of the button'),
        'Bakery',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Wallet').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a merchant'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bäckerei Müller'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Description'),
        'Bread',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Back on the list; the shortcut is stored with exactly these parts.
      expect(find.text('Shortcut saved.'), findsOneWidget);
      final s = h.shortcuts.shortcuts.single;
      expect(s.label, 'Bakery');
      expect(s.type, EntryType.expense);
      expect(s.accountId, 'a1');
      expect(s.categoryId, 'c-food');
      expect(s.merchantId, 'm-bakery');
      expect(s.note, 'Bread');
      expect(
        find.text('Test Wallet · Food · Bäckerei Müller · Bread'),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(chip('Bakery'), findsOneWidget);
    });

    m8Test('a shortcut needs a name, and nothing else', (tester) async {
      final h = await openApp(tester);
      await tester.tap(find.text('Create a shortcut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New shortcut'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Give the shortcut a name.'), findsOneWidget);
      expect(h.shortcuts.shortcuts, isEmpty);

      await tester.enterText(
        find.widgetWithText(TextField, 'Name of the button'),
        '  Bus   ticket ',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final s = h.shortcuts.shortcuts.single;
      expect(s.label, 'Bus ticket');
      expect(s.accountId, isNull);
      expect(s.categoryId, isNull);
      expect(s.merchantId, isNull);
      expect(s.note, isNull);
      expect(s.tagIds, isEmpty);
    });

    m8Test('a shortcut can have tags and a new merchant that the server does '
        'not know yet', (tester) async {
      final h = await openApp(tester);
      await tester.tap(find.text('Create a shortcut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New shortcut'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Name of the button'),
        'Kiosk',
      );
      await tester.tap(find.text('Choose a merchant'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Corner Kiosk');
      await tester.pump();
      await tester.tap(find.text('Add “Corner Kiosk” as a new merchant'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose tags'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trip'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final s = h.shortcuts.shortcuts.single;
      expect(s.newMerchantName, 'Corner Kiosk');
      expect(s.merchantId, isNull);
      expect(s.tagIds, ['t-trip']);
    });
  });

  group('M8 step 2: use it from home', () {
    m8Test('tap the button, type the amount, Save: the entry has everything '
        'the shortcut held', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(bakery(tagIds: ['t-trip'], accountId: 'a2'));
      await tester.pumpAndSettle();

      // Tap 1: the button. The form is already filled in.
      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      expect(find.text('New transaction'), findsOneWidget);
      expect(find.text('Test Savings'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Bäckerei Müller'), findsOneWidget);
      expect(find.text('Bread'), findsOneWidget);
      expect(find.text('Trip'), findsOneWidget);
      // The cursor is in the amount field already.
      final amount = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Amount'),
      );
      expect(amount.autofocus, isTrue);
      expect(amount.controller!.text, isEmpty);

      await typeAmount(tester, '3,40');
      // Tap 3: Save.
      await save(tester);

      final body = h.sure.createdBodies.single;
      expect(body['account_id'], 'a2');
      expect(body['category_id'], 'c-food');
      expect(body['merchant_id'], 'm-bakery');
      expect(body['name'], 'Bread');
      expect(body['tag_ids'], ['t-trip']);
      expect(body['nature'], 'expense');
      expect(body['amount'], '3.40');
      // The rules of every entry still hold.
      expect(body['source'], 'sure_companion');
      expect(body['external_id'], isNotEmpty);
      // The shortcut itself did not change.
      expect(h.shortcuts.shortcuts.single.note, 'Bread');
    });

    m8Test('a shortcut without an account uses the account used last; an '
        'income shortcut makes an income', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Pay day',
          type: EntryType.income,
          categoryId: 'c-pay',
        ),
      );
      await h.env.entries.createLocal(
        EntryDraft(
          type: EntryType.expense,
          accountId: 'a2',
          currency: 'EUR',
          amountCents: 100,
          date: '2026-11-13',
          categoryId: 'c-fun',
          name: 'Earlier',
        ),
      );
      now = now.add(const Duration(minutes: 1));
      await tester.pumpAndSettle();

      await tester.tap(chip('Pay day'));
      await tester.pumpAndSettle();
      expect(find.text('Test Savings'), findsOneWidget);
      await typeAmount(tester, '1000');
      await save(tester);

      // The earlier entry waited on the phone and goes out too; find ours.
      final body = h.sure.createdBodies.singleWhere(
        (b) => b['category_id'] == 'c-pay',
      );
      expect(body['account_id'], 'a2');
      expect(body['nature'], 'income');
      expect(body['category_id'], 'c-pay');
      // Without a note: the category's name, as for every entry (Q8).
      expect(body['name'], 'Salary');
    });

    m8Test('a typed merchant is made by the sync, once', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Kiosk',
          type: EntryType.expense,
          accountId: 'a1',
          categoryId: 'c-fun',
          newMerchantName: 'Corner Kiosk',
        ),
      );
      await tester.pumpAndSettle();

      for (final amount in ['1', '2']) {
        await tester.tap(chip('Kiosk'));
        await tester.pumpAndSettle();
        // The first time the merchant is new. Once the server has it, the
        // shortcut finds it by name and uses it: it is never made twice.
        expect(
          find.text(amount == '1' ? 'Corner Kiosk (new)' : 'Corner Kiosk'),
          findsOneWidget,
        );
        await typeAmount(tester, amount);
        await save(tester);
        await tester.pump(const Duration(seconds: 12));
      }
      expect(h.sure.merchantCreates, ['Corner Kiosk']);
      final made = h.sure.merchants.last['id'];
      expect(
        [for (final b in h.sure.createdBodies) b['merchant_id']],
        [made, made],
      );
    });

    m8Test('a typed merchant that the server has by now is used by its id', (
      tester,
    ) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Shop',
          type: EntryType.expense,
          accountId: 'a1',
          categoryId: 'c-fun',
          newMerchantName: 'test shop',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(chip('Shop'));
      await tester.pumpAndSettle();
      // Not "(new)": it is the merchant the server already has.
      expect(find.text('Test Shop'), findsOneWidget);
      expect(find.textContaining('(new)'), findsNothing);
      await typeAmount(tester, '1');
      await save(tester);
      expect(h.sure.merchantCreates, isEmpty);
      expect(h.sure.createdBodies.single['merchant_id'], 'm-shop');
    });

    m8Test('the form can still be changed, and a normal "+" entry is not '
        'filled in', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(bakery());
      await tester.pumpAndSettle();
      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Description (optional)'),
        'Rolls',
      );
      await typeAmount(tester, '2');
      await save(tester);
      expect(h.sure.createdBodies.single['name'], 'Rolls');
      await tester.pump(const Duration(seconds: 12));

      await openForm(tester);
      expect(find.text('Choose a category'), findsOneWidget);
      expect(find.text('Bäckerei Müller'), findsNothing);
      expect(find.text('Rolls'), findsNothing);
    });

    m8Test('offline: a shortcut works the same, and the entry waits on the '
        'phone', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(bakery());
      await tester.pumpAndSettle();
      h.sure.upHosts.clear();
      await h.controller.checkConnection(force: true);
      await tester.pumpAndSettle();
      expect(find.textContaining('Offline'), findsOneWidget);

      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      await typeAmount(tester, '3');
      await save(tester);

      expect(h.sure.createdBodies, isEmpty);
      final waiting = h.entries.notSynced.single;
      expect(waiting.syncState, SyncState.pendingCreate);
      expect(waiting.categoryId, 'c-food');
      expect(waiting.merchantId, 'm-bakery');
      expect(waiting.name, 'Bread');
      expect(waiting.accountId, 'a1');
    });

    m8Test('shortcuts survive a restart of the app', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(bakery());
      await tester.pumpAndSettle();
      await h.start(tester, size: const Size(400, 1400));
      expect(chip('Bakery'), findsOneWidget);
    });
  });

  group('M8 step 3: the server deletes something the shortcut points at', () {
    m8Test('a deleted category: the button and the list show a warning; the '
        'tap asks what to do', (tester) async {
      final sure = m8Server();
      final h = await openApp(tester, sure: sure);
      await h.env.shortcuts.create(bakery());
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.warning_amber), findsNothing);

      await serverChanged(tester, h, () => sure.removeCategory('c-food'));
      expect(find.byIcon(Icons.warning_amber), findsOneWidget);

      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      expect(find.text('This shortcut needs a change'), findsOneWidget);
      expect(
        find.text('Its category was deleted on the server.'),
        findsOneWidget,
      );
      // Nothing was opened or changed.
      // The form's title (the home button also says "New transaction", issue #88).
      expect(find.widgetWithText(AppBar, 'New transaction'), findsNothing);
      expect(h.shortcuts.shortcuts.single.categoryId, 'c-food');
    });

    m8Test('"Choose a replacement" opens the shortcut: the category is red '
        'and the shortcut cannot be saved until it is replaced', (
      tester,
    ) async {
      final sure = m8Server();
      final h = await openApp(tester, sure: sure);
      await h.env.shortcuts.create(bakery());
      await serverChanged(tester, h, () => sure.removeCategory('c-food'));

      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a replacement'));
      await tester.pumpAndSettle();
      expect(find.text('Edit shortcut'), findsOneWidget);
      expect(find.text('Not available any more'), findsOneWidget);

      // Saving as it is does not work: it says what to do.
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a replacement, or remove it.'), findsOneWidget);
      expect(find.text('Edit shortcut'), findsOneWidget);
      expect(h.shortcuts.shortcuts.single.categoryId, 'c-food');

      // Pick another category: the warning is gone at once.
      await tester.tap(find.text('Not available any more'));
      await tester.pumpAndSettle();
      expect(find.text('Food'), findsNothing, reason: 'deleted');
      await tester.tap(find.text('Fun'));
      await tester.pumpAndSettle();
      expect(find.text('Not available any more'), findsNothing);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts.single.categoryId, 'c-fun');
      expect(h.shortcuts.shortcuts.single.merchantId, 'm-bakery');
      expect(h.shortcuts.shortcuts.single.note, 'Bread');

      // The editor was opened from home, so we are back on home: the warning
      // is gone and the tap opens the form.
      expect(find.byIcon(Icons.warning_amber), findsNothing);
      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      expect(find.text('New transaction'), findsOneWidget);
      expect(find.text('Fun'), findsOneWidget);
    });

    m8Test('the missing category can also just be removed from the shortcut', (
      tester,
    ) async {
      final sure = m8Server();
      final h = await openApp(tester, sure: sure);
      await h.env.shortcuts.create(bakery());
      await serverChanged(tester, h, () => sure.removeCategory('c-food'));

      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a replacement'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove').first);
      await tester.pumpAndSettle();
      expect(find.text('Choose a category'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts.single.categoryId, isNull);
      expect(h.shortcuts.shortcuts.single.merchantId, 'm-bakery');
    });

    m8Test('"Use it without the missing parts" opens the form with the rest '
        'filled in and changes nothing in the shortcut', (tester) async {
      final sure = m8Server();
      final h = await openApp(tester, sure: sure);
      await h.env.shortcuts.create(bakery());
      await serverChanged(tester, h, () => sure.removeCategory('c-food'));

      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use it without the missing parts'));
      await tester.pumpAndSettle();
      expect(find.text('New transaction'), findsOneWidget);
      expect(find.text('Choose a category'), findsOneWidget);
      expect(find.text('Bäckerei Müller'), findsOneWidget);
      expect(find.text('Bread'), findsOneWidget);
      await typeAmount(tester, '2');
      await pickCategory(tester, 'Fun');
      await save(tester);
      expect(h.sure.createdBodies.single['category_id'], 'c-fun');
      expect(h.sure.createdBodies.single['merchant_id'], 'm-bakery');
      expect(
        h.shortcuts.shortcuts.single.categoryId,
        'c-food',
        reason: 'the shortcut keeps asking until the user fixes it',
      );
    });

    m8Test('Cancel in the question changes nothing', (tester) async {
      final sure = m8Server();
      final h = await openApp(tester, sure: sure);
      await h.env.shortcuts.create(bakery());
      await serverChanged(tester, h, () => sure.removeCategory('c-food'));
      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('This shortcut needs a change'), findsNothing);
      // The form's title (the home button also says "New transaction", issue #88).
      expect(find.widgetWithText(AppBar, 'New transaction'), findsNothing);
      expect(h.shortcuts.shortcuts, hasLength(1));
    });

    m8Test('a deleted merchant and a deleted tag are found too; removing the '
        'missing tags keeps the others', (tester) async {
      final sure = m8Server();
      final h = await openApp(tester, sure: sure);
      await h.env.shortcuts.create(bakery(tagIds: ['t-trip', 't-gift']));
      await serverChanged(tester, h, () {
        sure.removeMerchant('m-bakery');
        sure.removeTag('t-gift');
      });

      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      expect(
        find.text('Its merchant was deleted on the server.'),
        findsOneWidget,
      );
      expect(
        find.text('One of its tags was deleted on the server.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Choose a replacement'));
      await tester.pumpAndSettle();
      // Both missing parts are red; saving is refused until they are dealt with.
      expect(find.text('Not available any more'), findsNWidgets(2));
      await tester.tap(find.text('Remove the missing tags'));
      await tester.pumpAndSettle();
      expect(find.text('Trip'), findsOneWidget, reason: 'the good tag stays');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Edit shortcut'), findsOneWidget);
      expect(h.shortcuts.shortcuts.single.tagIds, ['t-trip', 't-gift']);

      // Replace the merchant with another one.
      await tester.tap(find.text('Not available any more'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Shop'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final s = h.shortcuts.shortcuts.single;
      expect(s.merchantId, 'm-shop');
      expect(s.tagIds, ['t-trip']);
      expect(s.categoryId, 'c-food');
      expect(find.byIcon(Icons.warning_amber), findsNothing);
    });

    m8Test('an account that is no longer shown on home counts as gone: the '
        'form would not offer it', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(bakery(accountId: 'a2'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.warning_amber), findsNothing);

      await h.env.accounts.setSelected('a2', false);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.warning_amber), findsOneWidget);
      await tester.tap(chip('Bakery'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Its account is gone from the server'),
        findsOneWidget,
      );
      // Without the account the form uses the account used last, and never
      // silently another one that was named in the shortcut.
      await tester.tap(find.text('Use it without the missing parts'));
      await tester.pumpAndSettle();
      expect(find.text('Test Wallet'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Showing the account again clears the warning.
      await h.env.accounts.setSelected('a2', true);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.warning_amber), findsNothing);
    });

    m8Test('a deleted account is replaced by "the account I used last" or '
        'another account in the editor', (tester) async {
      final sure = m8Server();
      final h = await openApp(tester, sure: sure);
      await h.env.shortcuts.create(bakery(accountId: 'a2'));
      await serverChanged(tester, h, () => sure.removeAccount('a2'));

      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.warning_amber), findsOneWidget);
      await tester.tap(find.text('Bakery'));
      await tester.pumpAndSettle();
      expect(find.text('Not available any more'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test Wallet').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts.single.accountId, 'a1');
    });
  });

  group('M8: the Shortcuts screen', () {
    m8Test('change an existing shortcut', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(bakery());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bakery'));
      await tester.pumpAndSettle();
      expect(find.text('Edit shortcut'), findsOneWidget);
      expect(find.text('Bäckerei Müller'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Name of the button'),
        'Baker',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Description'), '');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final s = h.shortcuts.shortcuts.single;
      expect(s.label, 'Baker');
      expect(s.note, isNull);
      expect(s.categoryId, 'c-food');
    });

    m8Test('reorder: the buttons on home follow the order', (tester) async {
      final h = await openApp(tester);
      for (final label in ['Bakery', 'Kiosk', 'Bus']) {
        await h.env.shortcuts.create(
          ShortcutDraft(label: label, type: EntryType.expense),
        );
      }
      await tester.pumpAndSettle();
      List<String> onHome() {
        final chips = ['Bakery', 'Kiosk', 'Bus'];
        final found = {for (final c in chips) c: tester.getTopLeft(chip(c))};
        return chips.toList()..sort((a, b) {
          final byRow = found[a]!.dy.compareTo(found[b]!.dy);
          return byRow != 0 ? byRow : found[a]!.dx.compareTo(found[b]!.dx);
        });
      }

      expect(onHome(), ['Bakery', 'Kiosk', 'Bus']);

      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      // Drag "Bus" (the last one) to the top by its handle.
      final handles = find.byTooltip('Drag to change the order');
      expect(handles, findsNWidgets(3));
      await tester.timedDrag(
        handles.at(2),
        const Offset(0, -260),
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();
      expect(
        [for (final s in h.shortcuts.shortcuts) s.label],
        ['Bus', 'Bakery', 'Kiosk'],
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(onHome(), ['Bus', 'Bakery', 'Kiosk']);
      // The order is kept in the database, not only on screen.
      expect(
        [for (final s in await h.env.shortcuts.loadAll()) s.label],
        ['Bus', 'Bakery', 'Kiosk'],
      );
    });

    m8Test('delete: asked first, and only the button goes', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(bakery());
      await h.env.entries.createLocal(
        EntryDraft(
          type: EntryType.expense,
          accountId: 'a1',
          currency: 'EUR',
          amountCents: 100,
          date: '2026-11-13',
          categoryId: 'c-food',
          name: 'Bread',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bakery'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete shortcut'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this shortcut?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts, hasLength(1));

      await tester.tap(find.byTooltip('Delete shortcut'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete shortcut'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts, isEmpty);
      expect(find.text('You have no shortcuts yet.'), findsOneWidget);
      // The entry made earlier is still there.
      expect(
        h.entries.notSynced.length + h.entries.history.length,
        greaterThan(0),
      );
    });

    testWidgets('a very long name and the largest text size on a small '
        'screen do not overflow', (tester) async {
      final h = await startedApp(
        tester,
        sure: m8Server(),
        clock: () => now,
        size: const Size(320, 640),
        textScale: 2,
      );
      current = h;
      for (final label in ['An extremely long shop name here ok', 'Bus']) {
        await h.env.shortcuts.create(
          ShortcutDraft(
            label: cleanShortcutLabel(label)!,
            type: EntryType.expense,
            accountId: 'a1',
            categoryId: 'c-food',
            merchantId: 'm-bakery',
            note: 'A fairly long note about what was bought here today',
            tagIds: const ['t-trip', 't-gift'],
          ),
        );
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await scrollTo(tester, find.text('Manage'));
      await tester.ensureVisible(find.text('Manage'));
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The list builds only what is near the screen: scroll to it first.
      // (A drag could start on a drag handle and move a shortcut instead.)
      await scrollTo(tester, find.text('Bus'));
      await tester.ensureVisible(find.text('Bus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bus'));
      await tester.pumpAndSettle();
      expect(find.text('Edit shortcut'), findsOneWidget);
      expect(tester.takeException(), isNull);
      current?.sync.appPaused();
      await finish(tester);
    });
  });

  group('M8 follow-up: how the buttons look', () {
    ShortcutDraft draftOf(
      String label, {
      String? categoryId,
      EntryType type = EntryType.expense,
      String? accountId,
      String? toAccountId,
    }) => ShortcutDraft(
      label: label,
      type: type,
      categoryId: categoryId,
      accountId: accountId,
      toAccountId: toAccountId,
    );

    m8Test('the outline has the colour of the category and its coloured icon '
        'comes before the name; the others stay plain', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(draftOf('Bakery', categoryId: 'c-food'));
      await h.env.shortcuts.create(draftOf('Games', categoryId: 'c-fun'));
      await h.env.shortcuts.create(draftOf('Bare'));
      await h.env.shortcuts.create(
        draftOf(
          'Move',
          type: EntryType.transferOut,
          accountId: 'a1',
          toAccountId: 'a2',
        ),
      );
      await tester.pumpAndSettle();

      final bakery = tester.widget<ActionChip>(chip('Bakery'));
      expect(bakery.side?.color, const Color(0xFFE99537));
      expect(bakery.side?.width, 2);
      expect(
        find.descendant(
          of: chip('Bakery'),
          matching: find.byIcon(LucideIcons.cake),
        ),
        findsOneWidget,
      );
      // The icon sits before the name.
      expect(
        tester.getTopLeft(find.byType(CategoryAvatar).first).dx,
        lessThan(tester.getTopLeft(find.text('Bakery')).dx),
      );

      final games = tester.widget<ActionChip>(chip('Games'));
      expect(games.side?.color, const Color(0xFF6471EB));
      expect(
        find.descendant(
          of: chip('Games'),
          matching: find.byIcon(LucideIcons.gamepad2),
        ),
        findsOneWidget,
      );

      // No category: no colour, no icon.
      expect(tester.widget<ActionChip>(chip('Bare')).side, isNull);
      expect(
        find.descendant(
          of: chip('Bare'),
          matching: find.byType(CategoryAvatar),
        ),
        findsNothing,
      );
    });

    m8Test('a transfer shortcut has the icon of two arrows and no colour', (
      tester,
    ) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        draftOf(
          'Move',
          type: EntryType.transferOut,
          accountId: 'a1',
          toAccountId: 'a2',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: chip('Move'),
          matching: find.byIcon(Icons.swap_horiz),
        ),
        findsOneWidget,
      );
      expect(tester.widget<ActionChip>(chip('Move')).side, isNull);
      // The list shows the same picture.
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.swap_horiz), findsOneWidget);
    });

    m8Test('a shortcut with a deleted category is outlined in the warning '
        'colour and loses the category icon until it is fixed', (tester) async {
      final sure = m8Server();
      final h = await openApp(tester, sure: sure);
      await h.env.shortcuts.create(draftOf('Bakery', categoryId: 'c-food'));
      await tester.pumpAndSettle();
      expect(find.byIcon(LucideIcons.cake), findsOneWidget);

      await serverChanged(tester, h, () => sure.removeCategory('c-food'));
      final error = Theme.of(tester.element(chip('Bakery'))).colorScheme.error;
      expect(tester.widget<ActionChip>(chip('Bakery')).side?.color, error);
      expect(find.byIcon(Icons.warning_amber), findsOneWidget);
      expect(find.byIcon(LucideIcons.cake), findsNothing);
    });
  });

  group('M8 follow-up: an amount in a shortcut', () {
    Future<void> openNewShortcut(WidgetTester tester) async {
      await tester.tap(find.text('Create a shortcut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New shortcut'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Name of the button'),
        'Coffee',
      );
    }

    Future<void> pickAccount(
      WidgetTester tester,
      int dropdown,
      String name,
    ) async {
      await tester.tap(
        find.byType(DropdownButtonFormField<String?>).at(dropdown),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    m8Test('saved with the currency of its account, and shown in the list', (
      tester,
    ) async {
      final h = await openApp(tester);
      await openNewShortcut(tester);
      await pickAccount(tester, 0, 'Test Wallet');
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (optional)'),
        '3,40',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final s = h.shortcuts.shortcuts.single;
      expect(s.amountCents, 340);
      expect(s.currency, 'EUR');
      expect(
        find.textContaining(h.accounts.money.format(const Money(340, 'EUR'))),
        findsOneWidget,
      );
    });

    m8Test('the amount is optional', (tester) async {
      final h = await openApp(tester);
      await openNewShortcut(tester);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final s = h.shortcuts.shortcuts.single;
      expect(s.amountCents, isNull);
      expect(s.currency, isNull);
    });

    m8Test('an amount needs an account, and has to be a good amount', (
      tester,
    ) async {
      final h = await openApp(tester);
      await openNewShortcut(tester);
      expect(
        find.text(
          "Choose an account first: the amount is in that account's currency.",
        ),
        findsOneWidget,
        reason: 'said before anything is typed',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (optional)'),
        '3,40',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts, isEmpty);
      expect(find.text('New shortcut'), findsWidgets);

      await pickAccount(tester, 0, 'Test Wallet');
      // Too many decimals for euros.
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (optional)'),
        '3,405',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts, isEmpty);

      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (optional)'),
        '0',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts, isEmpty, reason: 'zero is not an amount');
    });

    m8Test('the editor shows the saved amount, and it can be removed', (
      tester,
    ) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Coffee',
          type: EntryType.expense,
          accountId: 'a1',
          amountCents: 340,
          currency: 'EUR',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coffee'));
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Amount (optional)'),
      );
      expect(
        field.controller!.text,
        h.accounts.money.editable(const Money(340, 'EUR')),
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (optional)'),
        '',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts.single.amountCents, isNull);
      expect(h.shortcuts.shortcuts.single.currency, isNull);
    });

    m8Test('tap the button and Save: the amount is already in the form (two '
        'taps), and typing replaces it', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Coffee',
          type: EntryType.expense,
          accountId: 'a1',
          categoryId: 'c-food',
          amountCents: 340,
          currency: 'EUR',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(chip('Coffee'));
      await tester.pumpAndSettle();
      final amount = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Amount'),
      );
      final text = h.accounts.money.editable(const Money(340, 'EUR'));
      expect(amount.controller!.text, text);
      // Selected, so the first key typed replaces it.
      expect(amount.controller!.selection.start, 0);
      expect(amount.controller!.selection.end, text.length);

      await save(tester);
      expect(h.sure.createdBodies.single['amount'], '3.40');
      expect(h.sure.createdBodies.single['category_id'], 'c-food');
      await tester.pump(const Duration(seconds: 12));

      // The same button, another amount typed over it.
      await tester.tap(chip('Coffee'));
      await tester.pumpAndSettle();
      await typeAmount(tester, '5');
      await save(tester);
      expect(h.sure.createdBodies.last['amount'], '5.00');
      // The shortcut keeps its own amount.
      expect(h.shortcuts.shortcuts.single.amountCents, 340);
    });

    m8Test('an amount typed in euros is not used for an account that has '
        'another currency now', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Coffee',
          type: EntryType.expense,
          accountId: 'a1',
          categoryId: 'c-food',
          amountCents: 340,
          currency: 'GBP',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(chip('Coffee'));
      await tester.pumpAndSettle();
      final amount = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Amount'),
      );
      expect(amount.controller!.text, isEmpty);
      expect(find.text('Test Wallet'), findsOneWidget, reason: 'the rest is');
    });
  });

  group('M8 follow-up: transfer shortcuts', () {
    Future<void> openNewTransfer(WidgetTester tester) async {
      await tester.tap(find.text('Create a shortcut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New shortcut'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Name of the button'),
        'Rent',
      );
      await tester.tap(find.text('Transfer'));
      await tester.pumpAndSettle();
    }

    Future<void> pick(WidgetTester tester, int dropdown, String name) async {
      await tester.tap(
        find.byType(DropdownButtonFormField<String?>).at(dropdown),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    m8Test('make one: both accounts, an amount and a note; no category, '
        'merchant or tags', (tester) async {
      final h = await openApp(tester);
      await openNewTransfer(tester);
      expect(find.text('From account'), findsOneWidget);
      expect(find.text('To account'), findsOneWidget);
      expect(find.text('Category'), findsNothing);
      expect(find.text('Merchant'), findsNothing);
      expect(find.text('Tags'), findsNothing);

      await pick(tester, 0, 'Test Wallet');
      await pick(tester, 1, 'Test Savings');
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (optional)'),
        '50',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Description'),
        'Rent',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final s = h.shortcuts.shortcuts.single;
      expect(s.type, EntryType.transferOut);
      expect(s.accountId, 'a1');
      expect(s.toAccountId, 'a2');
      expect(s.amountCents, 5000);
      expect(s.currency, 'EUR');
      expect(s.note, 'Rent');
      expect(s.categoryId, isNull);
      expect(s.merchantId, isNull);
      expect(s.tagIds, isEmpty);
      expect(find.textContaining('Test Wallet → Test Savings'), findsOneWidget);
    });

    m8Test('it needs both accounts', (tester) async {
      final h = await openApp(tester);
      await openNewTransfer(tester);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Choose the account the money leaves.'), findsOneWidget);
      expect(h.shortcuts.shortcuts, isEmpty);

      await pick(tester, 0, 'Test Wallet');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Choose the account the money goes to'), findsWidgets);
      expect(h.shortcuts.shortcuts, isEmpty);
    });

    m8Test('the second account must have the same currency', (tester) async {
      final h = await openApp(tester);
      await h.env.accounts.setSelected('a3', true);
      await tester.pumpAndSettle();
      await openNewTransfer(tester);
      await pick(tester, 0, 'Test Wallet');
      await tester.tap(find.byType(DropdownButtonFormField<String?>).at(1));
      await tester.pumpAndSettle();
      expect(find.text('Test Savings'), findsWidgets);
      expect(find.text('Test Dollars'), findsNothing);
      await tester.tap(find.text('Test Savings').last);
      await tester.pumpAndSettle();

      // Another first account of another currency empties the second one.
      await pick(tester, 0, 'Test Dollars');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(h.shortcuts.shortcuts, isEmpty);
      expect(
        find.textContaining('needs a second account with the same currency'),
        findsOneWidget,
      );
    });

    m8Test('tap it: the transfer form opens with both accounts and the '
        'amount; Save sends the two halves', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Rent',
          type: EntryType.transferOut,
          accountId: 'a1',
          toAccountId: 'a2',
          amountCents: 5000,
          currency: 'EUR',
          note: 'Rent',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(chip('Rent'));
      await tester.pumpAndSettle();
      expect(find.text('From account'), findsOneWidget);
      expect(find.text('Test Wallet'), findsOneWidget);
      expect(find.text('Test Savings'), findsOneWidget);
      expect(find.text('Rent'), findsOneWidget);
      final amount = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Amount'),
      );
      expect(amount.controller!.text, isNotEmpty);

      await save(tester);
      final bodies = h.sure.createdBodies;
      expect(bodies, hasLength(2));
      final out = bodies.singleWhere((b) => b['nature'] == 'expense');
      final into = bodies.singleWhere((b) => b['nature'] == 'income');
      expect(out['account_id'], 'a1');
      expect(into['account_id'], 'a2');
      expect(out['amount'], '50.00');
      expect(into['amount'], '50.00');
      expect(out['name'], 'Rent');
    });

    m8Test('a transfer shortcut without an amount asks for it, like any '
        'transfer', (tester) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Rent',
          type: EntryType.transferOut,
          accountId: 'a1',
          toAccountId: 'a2',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(chip('Rent'));
      await tester.pumpAndSettle();
      await typeAmount(tester, '12,50');
      await save(tester);
      expect(h.sure.createdBodies, hasLength(2));
      expect(h.sure.createdBodies.first['amount'], '12.50');
    });

    m8Test('the second account was deleted: warning, a question, the red '
        'field in the editor, and "use anyway"', (tester) async {
      final sure = m8Server();
      final h = await openApp(tester, sure: sure);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Rent',
          type: EntryType.transferOut,
          accountId: 'a1',
          toAccountId: 'a2',
          amountCents: 5000,
          currency: 'EUR',
        ),
      );
      await serverChanged(tester, h, () => sure.removeAccount('a2'));
      expect(find.byIcon(Icons.warning_amber), findsOneWidget);
      expect(find.byIcon(Icons.swap_horiz), findsNothing);

      await tester.tap(chip('Rent'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('The account it moves money to is gone'),
        findsOneWidget,
      );

      // Use anyway: a transfer form with the first account and the amount, and
      // the second account left to choose.
      await tester.tap(find.text('Use it without the missing parts'));
      await tester.pumpAndSettle();
      expect(find.text('From account'), findsOneWidget);
      expect(find.text('Test Wallet'), findsOneWidget);
      final amount = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Amount'),
      );
      expect(amount.controller!.text, isNotEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Fix it: the editor shows the missing account in red even though no
      // other account is left, and refuses to save until it is dealt with.
      await tester.tap(chip('Rent'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a replacement'));
      await tester.pumpAndSettle();
      expect(find.text('Not available any more'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a replacement, or remove it.'), findsOneWidget);
      expect(h.shortcuts.shortcuts.single.toAccountId, 'a2');
    });

    m8Test('changing the type to expense drops the second account', (
      tester,
    ) async {
      final h = await openApp(tester);
      await h.env.shortcuts.create(
        const ShortcutDraft(
          label: 'Rent',
          type: EntryType.transferOut,
          accountId: 'a1',
          toAccountId: 'a2',
          amountCents: 5000,
          currency: 'EUR',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Expense'));
      await tester.pumpAndSettle();
      expect(find.text('To account'), findsNothing);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final s = h.shortcuts.shortcuts.single;
      expect(s.type, EntryType.expense);
      expect(s.toAccountId, isNull);
      expect(s.accountId, 'a1');
      expect(s.amountCents, 5000, reason: 'the amount and account stay');
    });
  });
}
