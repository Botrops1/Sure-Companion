// M6 test steps, as automated widget tests (with a fake server, not the real
// one): category colours, icons and order, tags, earlier notes, merchants, and
// the resolve screen for tags and merchants that were deleted.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/note_suggestions.dart';
import 'package:sure_companion/ui/widgets/category_avatar.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';

FakeSure m6Server() => FakeSure()
  ..upHosts.add('sure.example.ts.net')
  ..setAccount('a1', 'Test Wallet', cents: 123456)
  ..setAccount('a2', 'Test Savings', cents: 5000)
  ..setCategory('c-bakery', 'Bakery', color: '#e99537', icon: 'cake')
  ..setCategory('c-fun', 'Fun', color: '#6471eb', icon: 'gamepad-2')
  ..setCategory('c-groc', 'Groceries', color: '#4da568', icon: 'shopping-cart')
  ..setCategory(
    'c-fruit',
    'Fruit',
    parentId: 'c-groc',
    parentName: 'Groceries',
    color: '#4da568',
    icon: 'apple',
  )
  ..setCategory('c-odd', 'Odd one', color: '#db5a54', icon: 'no-such-icon')
  ..setTag('t-trip', 'Trip', color: '#3b82f6')
  ..setTag('t-gift', 'Gift', color: '#df4e92')
  ..setMerchant('m-shop', 'Test Shop')
  ..setMerchant('m-bakery', 'Bäckerei Müller');

void main() {
  late DateTime now;
  AppHarness? current;
  setUp(() => now = DateTime(2026, 11, 13, 9, 15));

  Future<AppHarness> openApp(WidgetTester tester, {FakeSure? sure}) async {
    final h = await startedApp(
      tester,
      sure: sure ?? m6Server(),
      clock: () => now,
      size: const Size(400, 1400),
    );
    current = h;
    return h;
  }

  void m6Test(String name, Future<void> Function(WidgetTester tester) body) {
    testWidgets(name, (tester) async {
      await body(tester);
      current?.sync.appPaused();
      await finish(tester);
    });
  }

  EntryDraft draft({
    String categoryId = 'c-bakery',
    String name = 'Bread',
    String? merchantId,
    List<String> tagIds = const [],
  }) => EntryDraft(
    type: EntryType.expense,
    accountId: 'a1',
    currency: 'EUR',
    amountCents: 1250,
    date: '2026-11-13',
    categoryId: categoryId,
    name: name,
    merchantId: merchantId,
    tagIds: tagIds,
  );

  Future<void> openPicker(WidgetTester tester) async {
    await scrollTo(tester, find.text('Choose a category'));
    await tester.ensureVisible(find.text('Choose a category'));
    await tester.tap(find.text('Choose a category'));
    await tester.pumpAndSettle();
  }

  /// The names in the picker from top to bottom.
  List<String> pickerOrder(WidgetTester tester) {
    final names = ['Bakery', 'Fruit', 'Fun', 'Groceries', 'Odd one'];
    final found = <String, double>{
      for (final n in names)
        if (find.text(n).evaluate().isNotEmpty)
          n: tester.getTopLeft(find.text(n).first).dy,
    };
    return (found.keys.toList()
      ..sort((a, b) => found[a]!.compareTo(found[b]!)));
  }

  group('M6 step 1: categories show the colours and icons of the web app', () {
    m6Test('the picker has a coloured tile with the icon of each category', (
      tester,
    ) async {
      await openApp(tester);
      await openForm(tester);
      await openPicker(tester);

      expect(find.byType(CategoryAvatar), findsNWidgets(5));
      expect(find.byIcon(LucideIcons.cake), findsOneWidget);
      expect(find.byIcon(LucideIcons.gamepad2), findsOneWidget);
      expect(find.byIcon(LucideIcons.shoppingCart), findsOneWidget);
      expect(find.byIcon(LucideIcons.apple), findsOneWidget);
      // An icon the app does not know: a coloured circle with the first letter.
      expect(find.text('O'), findsOneWidget);
      final colours = tester
          .widgetList<Container>(find.byType(Container))
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .map((d) => d.color)
          .toSet();
      expect(
        colours,
        containsAll([
          const Color(0xFFE99537),
          const Color(0xFF6471EB),
          const Color(0xFF4DA568),
          const Color(0xFFDB5A54),
        ]),
      );
    });

    m6Test('a subcategory sits under its parent; the form then shows both '
        'names with the tile', (tester) async {
      final h = await openApp(tester);
      await openForm(tester);
      await openPicker(tester);
      final parent = tester.getTopLeft(find.text('Groceries'));
      final child = tester.getTopLeft(find.text('Fruit'));
      expect(child.dy, greaterThan(parent.dy));
      expect(child.dx, greaterThan(parent.dx), reason: 'indented');

      await tester.tap(find.text('Fruit'));
      await tester.pumpAndSettle();
      expect(find.text('Groceries › Fruit'), findsOneWidget);
      expect(find.byIcon(LucideIcons.apple), findsOneWidget);
      await typeAmount(tester, '2');
      await save(tester);
      expect(h.sure.createdBodies.single['category_id'], 'c-fruit');
    });
  });

  group('M6 step 2: the most used category moves to the top', () {
    m6Test('after several Groceries entries it is first; "by name" in the '
        'menu puts it back, and the choice is kept', (tester) async {
      final h = await openApp(tester);
      await openForm(tester);
      await openPicker(tester);
      // Nothing used yet: alphabetical (with the subcategory under its parent).
      expect(pickerOrder(tester), [
        'Bakery',
        'Fun',
        'Groceries',
        'Fruit',
        'Odd one',
      ]);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      for (var i = 0; i < 3; i++) {
        now = now.add(const Duration(seconds: 1));
        await h.env.entries.createLocal(draft(categoryId: 'c-groc'));
      }
      await h.env.entries.createLocal(draft(categoryId: 'c-fun'));
      await tester.pumpAndSettle();

      await openForm(tester);
      await openPicker(tester);
      expect(pickerOrder(tester), [
        'Groceries',
        'Fruit',
        'Fun',
        'Bakery',
        'Odd one',
      ]);

      await tester.tap(find.byTooltip('Order'));
      await tester.pumpAndSettle();
      expect(find.text('Most used first'), findsOneWidget);
      await tester.tap(find.text('By name'));
      await tester.pumpAndSettle();
      expect(pickerOrder(tester), [
        'Bakery',
        'Fun',
        'Groceries',
        'Fruit',
        'Odd one',
      ]);

      // Kept on the phone: a new controller (a restarted app) reads it again.
      final again = h.env.newLookups();
      await again.load();
      expect(again.categorySort.dbName, 'name');
      again.dispose();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
    });
  });

  group('M6 step 3: tag an entry with 2 tags', () {
    m6Test('the chips have the colour of the tag; both reach the server', (
      tester,
    ) async {
      final h = await openApp(tester);
      await openForm(tester);
      await typeAmount(tester, '8');
      await pickCategory(tester, 'Bakery');
      await scrollTo(tester, find.text('Choose tags'));
      await tester.ensureVisible(find.text('Choose tags'));
      await tester.tap(find.text('Choose tags'));
      await tester.pumpAndSettle();
      expect(find.text('Trip'), findsOneWidget);
      expect(find.text('Gift'), findsOneWidget);
      await tester.tap(find.text('Trip'));
      await tester.tap(find.text('Gift'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(Chip, 'Trip'), findsOneWidget);
      expect(find.widgetWithText(Chip, 'Gift'), findsOneWidget);
      await save(tester);

      expect(h.sure.createdBodies.single['tag_ids'], ['t-trip', 't-gift']);
      expect(
        (h.sure.transactions.single['tags'] as List).map((t) => t['name']),
        ['Trip', 'Gift'],
      );
    });

    m6Test('with no tags on the server the picker says how to make some', (
      tester,
    ) async {
      final sure = m6Server()
        ..removeTag('t-trip')
        ..removeTag('t-gift');
      await openApp(tester, sure: sure);
      await openForm(tester);
      await scrollTo(tester, find.text('Choose tags'));
      await tester.ensureVisible(find.text('Choose tags'));
      await tester.tap(find.text('Choose tags'));
      await tester.pumpAndSettle();
      expect(find.textContaining('There are no tags yet'), findsOneWidget);
    });
  });

  group('Issue #61: a tag made in the app', () {
    m6Test('typing a new name offers "Create", the chip says (new), and the '
        'tag is made on the server before the entry arrives', (tester) async {
      final h = await openApp(tester);
      await openForm(tester);
      await typeAmount(tester, '8');
      await pickCategory(tester, 'Bakery');
      await scrollTo(tester, find.text('Choose tags'));
      await tester.ensureVisible(find.text('Choose tags'));
      await tester.tap(find.text('Choose tags'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Concert');
      await tester.pumpAndSettle();
      expect(find.text('Create the tag \u201cConcert\u201d'), findsOneWidget);
      // A name that exists has nothing to create.
      await tester.enterText(find.byType(TextField), 'trip');
      await tester.pumpAndSettle();
      expect(find.textContaining('Create the tag'), findsNothing);

      await tester.enterText(find.byType(TextField), 'Concert');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create the tag \u201cConcert\u201d'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilterChip, 'Concert (new)'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(Chip, 'Concert (new)'), findsOneWidget);
      await save(tester);

      expect(h.sure.tagCreates, ['Concert']);
      final id = h.sure.tags.firstWhere((t) => t['name'] == 'Concert')['id'];
      expect(h.sure.createdBodies.single['tag_ids'], [id]);
    });
  });

  group('Issue #58: an entry split between two accounts', () {
    Future<void> chooseSecond(WidgetTester tester, String name) async {
      final field = find.widgetWithText(
        DropdownButtonFormField<String>,
        'Second account',
      );
      await scrollTo(tester, field);
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    Future<void> startSplit(WidgetTester tester) async {
      await typeAmount(tester, '8');
      await pickCategory(tester, 'Bakery');
      final button = find.byKey(const ValueKey('account-split-button'));
      await scrollTo(tester, button);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    bool enabled(WidgetTester tester, String key) =>
        tester.widget<IconButton>(find.byKey(ValueKey(key))).onPressed != null;

    m6Test('two entries are made, one per account, with their own amounts', (
      tester,
    ) async {
      final h = await openApp(tester);
      await openForm(tester);
      await startSplit(tester);
      await chooseSecond(tester, 'Test Savings');
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount for the second account'),
        '3,50',
      );
      await tester.pump();
      await save(tester);

      final bodies = h.sure.createdBodies;
      expect(bodies, hasLength(2));
      final byAccount = {for (final b in bodies) b['account_id']: b};
      expect(byAccount['a1']!['amount'], '8.00');
      expect(byAccount['a2']!['amount'], '3.50');
      expect({for (final b in bodies) b['category_id']}, {'c-bakery'});
      expect({for (final b in bodies) b['external_id']}, hasLength(2));
    });

    m6Test('without a second account or amount nothing is saved and the form '
        'says what is missing', (tester) async {
      final h = await openApp(tester);
      await openForm(tester);
      await startSplit(tester);
      await save(tester);
      expect(find.text('Choose the second account.'), findsOneWidget);
      expect(h.sure.createdBodies, isEmpty);
      expect(find.text('Save'), findsOneWidget, reason: 'still on the form');
    });

    m6Test('the account split button is a small icon button next to the '
        'account field, like the one next to the category field', (
      tester,
    ) async {
      await openApp(tester);
      await openForm(tester);
      final account = find.byKey(const ValueKey('account-split-button'));
      final category = find.byKey(const ValueKey('split-button'));
      await scrollTo(tester, account);
      expect(account, findsOneWidget);
      expect(find.byTooltip('Split between two accounts'), findsOneWidget);
      expect(category, findsOneWidget);
      expect(tester.getSize(account), tester.getSize(category));
    });

    m6Test('while the accounts are split the category split is off, and the '
        'other way round', (tester) async {
      await openApp(tester);
      await openForm(tester);
      await startSplit(tester);
      expect(enabled(tester, 'split-button'), isFalse);
      expect(
        find.textContaining('Splitting by category is off'),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('Remove the split'));
      await tester.ensureVisible(find.text('Remove the split'));
      await tester.tap(find.text('Remove the split'));
      await tester.pumpAndSettle();
      expect(enabled(tester, 'split-button'), isTrue);

      // Now the other way round: split by category first.
      await tester.ensureVisible(find.byKey(const ValueKey('split-button')));
      await tester.tap(find.byKey(const ValueKey('split-button')));
      await tester.pumpAndSettle();
      final account = find.byKey(const ValueKey('account-split-button'));
      await scrollTo(tester, account);
      expect(enabled(tester, 'account-split-button'), isFalse);
      expect(
        find.text(
          'Splitting by account is off while the categories are split.',
        ),
        findsOneWidget,
      );
    });

    m6Test('a split cannot be kept as a draft, and removing it brings the '
        'draft button back', (tester) async {
      await openApp(tester);
      await openForm(tester);
      await startSplit(tester);
      expect(
        find.text('A split cannot be kept as a draft. Remove the split first.'),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('Remove the split'));
      await tester.ensureVisible(find.text('Remove the split'));
      await tester.tap(find.text('Remove the split'));
      await tester.pumpAndSettle();
      expect(find.text('Second account'), findsNothing);
      expect(find.textContaining('A split cannot be kept'), findsNothing);
    });
  });

  group('M6 step 4: earlier notes after three letters', () {
    m6Test('"Bäc" shows up to 3 earlier notes; tapping one fills the note; the '
        'new note is remembered', (tester) async {
      final h = await openApp(tester);
      await h.env.lookups.replaceUsageFromSeed(
        categoryCounts: const {},
        notes: {
          'Bäckerei Müller': NoteCandidate(
            'Bäckerei Müller',
            4,
            DateTime(2026, 11, 1),
          ),
          'Bäckerei Schmidt': NoteCandidate(
            'Bäckerei Schmidt',
            9,
            DateTime(2026, 11, 2),
          ),
          'Bäcker am Eck': NoteCandidate(
            'Bäcker am Eck',
            2,
            DateTime(2026, 11, 3),
          ),
          'Bäcksteinweg': NoteCandidate(
            'Bäcksteinweg',
            1,
            DateTime(2026, 11, 4),
          ),
          'Tankstelle': NoteCandidate('Tankstelle', 7, DateTime(2026, 11, 5)),
        },
        seededAt: now,
      );
      await tester.pumpAndSettle();
      await openForm(tester);
      await typeAmount(tester, '3,40');
      await pickCategory(tester, 'Bakery');
      final note = find.widgetWithText(TextField, 'Note (optional)');
      await scrollTo(tester, note);

      await tester.enterText(note, 'Bä');
      await tester.pump();
      expect(find.byType(ActionChip), findsNothing, reason: 'two letters');

      await tester.enterText(note, 'Bäc');
      await tester.pump();
      expect(find.byType(ActionChip), findsNWidgets(3));
      expect(
        find.text('Bäckerei Schmidt'),
        findsOneWidget,
        reason: 'most used',
      );
      expect(find.text('Tankstelle'), findsNothing);

      await tester.tap(find.text('Bäckerei Schmidt'));
      await tester.pump();
      expect(
        find.widgetWithText(TextField, 'Bäckerei Schmidt'),
        findsOneWidget,
      );
      await save(tester);
      expect(h.sure.createdBodies.single['name'], 'Bäckerei Schmidt');

      final notes = {
        for (final n in await h.env.lookups.loadNotes()) n.text: n.useCount,
      };
      expect(notes['Bäckerei Schmidt'], 10, reason: 'counted once more');
    });

    m6Test('a note that is only the category name is not remembered', (
      tester,
    ) async {
      final h = await openApp(tester);
      await openForm(tester);
      await typeAmount(tester, '3');
      await pickCategory(tester, 'Bakery');
      await save(tester);
      expect(h.sure.createdBodies.single['name'], 'Bakery');
      expect(await h.env.lookups.loadNotes(), isEmpty);
    });
  });

  group('M6 step 5: pick a merchant', () {
    m6Test('an existing merchant is sent; a typed new one is made first, and '
        'the empty note then takes the merchant name (decision Q8)', (
      tester,
    ) async {
      final h = await openApp(tester);
      await openForm(tester);
      await typeAmount(tester, '4,20');
      await pickCategory(tester, 'Bakery');
      await scrollTo(tester, find.text('Choose a merchant'));
      await tester.ensureVisible(find.text('Choose a merchant'));
      await tester.tap(find.text('Choose a merchant'));
      await tester.pumpAndSettle();
      expect(find.text('Test Shop'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'bäck');
      await tester.pump();
      expect(find.text('Test Shop'), findsNothing, reason: 'search');
      expect(find.text('Bäckerei Müller'), findsOneWidget);
      await tester.tap(find.text('Bäckerei Müller'));
      await tester.pumpAndSettle();
      expect(find.text('Bäckerei Müller'), findsOneWidget);
      await save(tester);
      expect(h.sure.createdBodies.single['merchant_id'], 'm-bakery');
      expect(h.sure.createdBodies.single['name'], 'Bäckerei Müller');
      expect(h.sure.transactions.single['merchant']['name'], 'Bäckerei Müller');
      await tester.pump(const Duration(seconds: 12));

      // A name that is not there yet.
      await openForm(tester);
      await typeAmount(tester, '1');
      await pickCategory(tester, 'Bakery');
      await scrollTo(tester, find.text('Choose a merchant'));
      await tester.ensureVisible(find.text('Choose a merchant'));
      await tester.tap(find.text('Choose a merchant'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Corner Kiosk');
      await tester.pump();
      await tester.tap(find.text('Add “Corner Kiosk” as a new merchant'));
      await tester.pumpAndSettle();
      expect(find.text('Corner Kiosk (new)'), findsOneWidget);
      await save(tester);
      expect(h.sure.merchantCreates, ['Corner Kiosk']);
      final made = h.sure.merchants.last['id'];
      expect(h.sure.createdBodies.last['merchant_id'], made);
      expect(h.sure.createdBodies.last['name'], 'Corner Kiosk');
    });

    m6Test('a typed name that already exists is not offered as new', (
      tester,
    ) async {
      await openApp(tester);
      await openForm(tester);
      await scrollTo(tester, find.text('Choose a merchant'));
      await tester.ensureVisible(find.text('Choose a merchant'));
      await tester.tap(find.text('Choose a merchant'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'test shop');
      await tester.pump();
      expect(find.textContaining('as a new merchant'), findsNothing);
      expect(find.text('Test Shop'), findsOneWidget);
    });

    m6Test('an entry that the server has can change its merchant but not '
        'remove it', (tester) async {
      final h = await openApp(tester);
      now = now.add(const Duration(seconds: 1));
      await h.env.entries.createLocal(
        draft(merchantId: 'm-shop', name: 'Roll'),
      );
      await h.sync.syncNow();
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transaction history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Roll'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Test Shop'));
      await tester.ensureVisible(find.text('Test Shop'));
      await tester.tap(find.text('Test Shop'));
      await tester.pumpAndSettle();
      expect(find.text('No merchant'), findsNothing);
      expect(
        find.textContaining('can be replaced, but not removed'),
        findsOneWidget,
      );
      await tester.tap(find.text('Bäckerei Müller'));
      await tester.pumpAndSettle();
      await save(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(h.sure.transactions.single['merchant']['id'], 'm-bakery');
    });
  });

  group('plan 6.2 step 3 on screen: a tag or merchant deleted in the web app '
      'while an entry waited', () {
    m6Test('a deleted tag: "Remove the missing tags" lets the entry go', (
      tester,
    ) async {
      final sure = m6Server();
      final h = await openApp(tester, sure: sure);
      await h.env.entries.createLocal(draft(tagIds: ['t-trip', 't-gift']));
      sure.removeTag('t-gift');
      await h.controller.checkConnection(force: true, refreshLookups: true);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      expect(sure.createCalls, isEmpty);
      await ensureStatusCardOpen(tester);
      expect(
        find.textContaining('1 entry needs your attention'),
        findsOneWidget,
      );
      await closeStatusCard(tester);

      await tester.tap(find.text('Transaction history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bread'));
      await tester.pumpAndSettle();
      expect(find.text('A tag is gone'), findsOneWidget);
      await tester.tap(find.text('Remove the missing tags'));
      await tester.pumpAndSettle();
      expect(sure.createdBodies.single['tag_ids'], ['t-trip']);
      expect(find.text('Needs your attention'), findsNothing);
    });

    m6Test('a deleted merchant: pick another; the entry is not sent before', (
      tester,
    ) async {
      final sure = m6Server();
      final h = await openApp(tester, sure: sure);
      await h.env.entries.createLocal(draft(merchantId: 'm-shop'));
      sure.removeMerchant('m-shop');
      await h.controller.checkConnection(force: true, refreshLookups: true);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      expect(sure.createCalls, isEmpty);

      await tester.tap(find.text('Transaction history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bread'));
      await tester.pumpAndSettle();
      expect(find.text('The merchant is gone'), findsOneWidget);
      // Never sent without the user's choice, and "use" needs a merchant.
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Use this merchant'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Choose a merchant'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bäckerei Müller'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use this merchant'));
      await tester.pumpAndSettle();
      expect(sure.createdBodies.single['merchant_id'], 'm-bakery');
    });
  });

  m6Test('the new screens do not overflow on a small screen with large text', (
    tester,
  ) async {
    final h = await startedApp(
      tester,
      sure: m6Server(),
      clock: () => now,
      size: const Size(360, 640),
      textScale: 1.6,
    );
    current = h;
    await openForm(tester);
    await openPicker(tester);
    expect(tester.takeException(), isNull, reason: 'category picker');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Choose a merchant'));
    await scrollIntoReach(tester, find.text('Choose a merchant'));
    await tester.tap(find.text('Choose a merchant'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'merchant picker');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Choose tags'));
    await scrollIntoReach(tester, find.text('Choose tags'));
    await tester.tap(find.text('Choose tags'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'tag picker');
  });
}
