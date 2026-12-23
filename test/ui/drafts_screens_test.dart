// Drafts and payment notifications (decision Q25), as automated widget tests
// with a fake server and a fake Android notification listener.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/draft.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/notification_mask.dart';
import 'package:sure_companion/security/notification_reader.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';

const wallet = 'com.example.testwallet';

FakeSure draftServer() => FakeSure()
  ..upHosts.add('sure.example.ts.net')
  ..setAccount('a1', 'Test Wallet', cents: 123456)
  ..setAccount('a2', 'Test Savings', cents: 5000)
  ..setCategory('c-food', 'Food')
  ..setMerchant('m-shop', 'Test Shop');

void main() {
  late DateTime now;
  AppHarness? current;
  setUp(() => now = DateTime(2026, 11, 18, 9, 15));

  Future<AppHarness> openApp(WidgetTester tester, {FakeSure? sure}) async {
    final h = await startedApp(
      tester,
      sure: sure ?? draftServer(),
      clock: () => now,
      size: const Size(400, 1600),
    );
    current = h;
    return h;
  }

  void draftTest(String name, Future<void> Function(WidgetTester t) body) {
    testWidgets(name, (tester) async {
      await body(tester);
      current?.sync.appPaused();
      await finish(tester);
    });
  }

  Finder saveAsDraft() => find.widgetWithText(TextButton, 'Save as draft');

  Future<void> tapDraftButton(WidgetTester tester) async {
    await scrollTo(tester, saveAsDraft());
    await scrollIntoReach(tester, saveAsDraft());
    await tester.tap(saveAsDraft());
    await tester.pumpAndSettle();
  }

  /// A Wallet message, read by a mask, waiting in the fake listener.
  Future<void> walletPayment(
    AppHarness h,
    WidgetTester tester, {
    String id = '00000000-0000-4000-8000-00000000000a',
    String text = '€12.50 with Visa •••• 1234',
  }) async {
    await h.notificationReader.addApp(
      const InstalledApp(package: wallet, label: 'Test Wallet Pay'),
    );
    await h.notificationReader.createMask(
      wallet,
      const NotificationMaskDraft(
        type: EntryType.expense,
        titlePattern: '{merchant}',
        textPattern: '{amount} with *',
      ),
    );
    await h.notificationReader.setEnabled(true);
    await tester.pumpAndSettle();
    h.env.notificationReader.post(
      NotificationCapture(
        id: id,
        package: wallet,
        postedAt: DateTime(2026, 11, 18, 8, 50),
        title: 'Test Shop',
        text: text,
      ),
    );
    await h.notificationReader.importNow();
    await tester.pumpAndSettle();
  }

  draftTest('no drafts: no Drafts section on home', (tester) async {
    await openApp(tester);
    expect(find.text('Drafts'), findsNothing);
    expect(find.text('Shortcuts'), findsOneWidget);
  });

  draftTest('"Save as draft" keeps it on the phone, sends nothing, and the '
      'section appears above the shortcuts', (tester) async {
    final h = await openApp(tester);
    await openForm(tester);
    await typeAmount(tester, '12,50');
    // A quiet text button under the filled Save button.
    expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
    await tapDraftButton(tester);

    expect(find.textContaining('Saved as draft'), findsOneWidget);
    expect(find.text('Drafts'), findsOneWidget);
    expect(find.textContaining('12,50'), findsWidgets);
    expect(
      tester.getTopLeft(find.text('Drafts')).dy,
      lessThan(tester.getTopLeft(find.text('Shortcuts')).dy),
    );
    expect(h.sure.createdBodies, isEmpty, reason: 'a draft is never sent');
    expect(await h.env.entries.loadNotSynced(), isEmpty);
  });

  draftTest('a typed amount must still be valid for a draft', (tester) async {
    final h = await openApp(tester);
    await openForm(tester);
    await typeAmount(tester, '12,505');
    await tapDraftButton(tester);
    expect(find.text('Drafts'), findsNothing);
    expect(await h.env.drafts.loadAll(), isEmpty);
    expect(find.textContaining('decimals'), findsWidgets);
  });

  /// Makes a draft with a note, as if saved at [at]; returns after it shows.
  Future<void> noteDraft(
    AppHarness h,
    WidgetTester tester,
    String note,
    DateTime at,
  ) async {
    now = at;
    await h.env.drafts.create(
      DraftContent(type: EntryType.expense, date: '2026-11-18', note: note),
    );
    await tester.pumpAndSettle();
  }

  Finder draftsCount() => find.byKey(const Key('drafts-count'));
  Finder draftsToggle() => find.byKey(const Key('drafts-toggle'));

  draftTest('one draft: "(1 item)" and no button (issue #47)', (tester) async {
    final h = await openApp(tester);
    await noteDraft(h, tester, 'First', DateTime(2026, 11, 18, 9));

    expect(find.text('First'), findsOneWidget);
    expect(tester.widget<Text>(draftsCount()).data, '(1 item)');
    expect(draftsToggle(), findsNothing);
  });

  draftTest('several drafts: only the oldest is shown, with the count; '
      '"Show all" opens the list and "Show fewer" closes it (issue #47)', (
    tester,
  ) async {
    final h = await openApp(tester);
    // Saved out of order on purpose: the oldest is by time, not by position.
    await noteDraft(h, tester, 'Second', DateTime(2026, 11, 18, 10));
    await noteDraft(h, tester, 'First', DateTime(2026, 11, 18, 9));
    await noteDraft(h, tester, 'Third', DateTime(2026, 11, 18, 11));

    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsNothing);
    expect(find.text('Third'), findsNothing);
    expect(
      tester.widget<Text>(draftsCount()).data,
      '(1 item shown and 2 more)',
    );
    expect(find.text('Show all'), findsOneWidget);
    // The count belongs to the heading (beside it, or under it when the line is
    // too narrow, as in the wide test font); the button is on the right.
    final heading = tester.getRect(find.text('Drafts'));
    final count = tester.getRect(draftsCount());
    expect(count.left >= heading.right || count.top >= heading.bottom, isTrue);
    expect(tester.getRect(draftsToggle()).left, greaterThan(heading.right));

    await tester.tap(draftsToggle());
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(draftsCount()).data, '(3 items)');
    // Oldest first, also in the full list.
    final first = tester.getTopLeft(find.text('First')).dy;
    final second = tester.getTopLeft(find.text('Second')).dy;
    final third = tester.getTopLeft(find.text('Third')).dy;
    expect(first, lessThan(second));
    expect(second, lessThan(third));
    expect(find.text('Show fewer'), findsOneWidget);

    await tester.tap(draftsToggle());
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsNothing);
    expect(find.text('Show all'), findsOneWidget);
  });

  draftTest('when the shown draft goes, the next oldest comes into view', (
    tester,
  ) async {
    final h = await openApp(tester);
    await noteDraft(h, tester, 'First', DateTime(2026, 11, 18, 9));
    await noteDraft(h, tester, 'Second', DateTime(2026, 11, 18, 10));

    final firstId = (await h.env.drafts.loadAll()).last.id;
    await h.env.drafts.delete(firstId);
    await tester.pumpAndSettle();

    expect(find.text('Second'), findsOneWidget);
    expect(tester.widget<Text>(draftsCount()).data, '(1 item)');
    expect(draftsToggle(), findsNothing);
  });

  draftTest('finishing a draft makes the entry and removes the draft', (
    tester,
  ) async {
    final h = await openApp(tester);
    await openForm(tester);
    await typeAmount(tester, '7,20');
    await tapDraftButton(tester);

    await tester.tap(find.text('Draft'));
    await tester.pumpAndSettle();
    expect(find.text('Finish draft'), findsOneWidget);
    expect(find.widgetWithText(TextField, '7,20'), findsOneWidget);
    await pickCategory(tester, 'Food');
    await save(tester);
    await tester.pumpAndSettle();

    expect(h.sure.createdBodies, hasLength(1));
    expect(h.sure.createdBodies.single['amount'], isNotNull);
    expect(await h.env.drafts.loadAll(), isEmpty);
    expect(find.text('Drafts'), findsNothing);
  });

  draftTest('a draft can be deleted from the form', (tester) async {
    final h = await openApp(tester);
    await openForm(tester);
    await tapDraftButton(tester);
    await tester.tap(find.text('Draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete draft'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this draft?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete draft'));
    await tester.pumpAndSettle();
    expect(await h.env.drafts.loadAll(), isEmpty);
    expect(find.text('Drafts'), findsNothing);
  });

  draftTest('a Wallet message becomes a draft with amount and merchant; the '
      'form shows the message text', (tester) async {
    final h = await openApp(tester);
    await walletPayment(h, tester);

    expect(find.text('Drafts'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(find.text('Test Shop'), findsOneWidget);
    expect(h.env.notificationReader.waiting, isEmpty);

    await tester.tap(find.text('Test Shop'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '12,50'), findsOneWidget);
    // The typed merchant name matches a merchant the server has: its id is used.
    expect(find.text('Test Shop'), findsOneWidget);
    await scrollTo(tester, find.text('From the notification'));
    expect(find.text('From the notification'), findsOneWidget);
    expect(find.textContaining('€12.50 with Visa'), findsOneWidget);
  });

  /// The amount field's editing part (to see whether it has the keyboard).
  EditableText amountEditable(WidgetTester tester) => tester.widget(
    find.descendant(
      of: find.byType(TextField).first,
      matching: find.byType(EditableText),
    ),
  );

  draftTest(
    'issue #99: a draft opens without the keyboard; a new transaction still '
    'starts in the amount field',
    (tester) async {
      final h = await openApp(tester);
      await walletPayment(h, tester);
      await tester.tap(find.text('Test Shop'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, '12,50'), findsOneWidget);
      expect(amountEditable(tester).focusNode.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      // Tapping the amount still lets the user type.
      await tester.tap(find.widgetWithText(TextField, '12,50'));
      await tester.pumpAndSettle();
      expect(amountEditable(tester).focusNode.hasFocus, isTrue);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await openForm(tester);
      expect(amountEditable(tester).focusNode.hasFocus, isTrue);
    },
  );

  FakeSure serverWithEarlierShop() => draftServer()
    ..setTag('t-home', 'Home')
    ..addWebTransaction(
      accountId: 'a1',
      date: '2026-11-10',
      cents: 3410,
      name: 'Weekly shop',
      categoryId: 'c-food',
      merchantId: 'm-shop',
      tagIds: ['t-home'],
    );

  draftTest('issue #95: a notification draft offers the category, note and '
      'tags of the last entry with the same merchant', (tester) async {
    final h = await openApp(tester, sure: serverWithEarlierShop());
    await h.sync.refresh();
    await tester.pumpAndSettle();
    await walletPayment(h, tester);
    await tester.tap(find.text('Test Shop'));
    await tester.pumpAndSettle();

    final box = find.byKey(const ValueKey('similar-entry'));
    await scrollTo(tester, box);
    expect(find.text('Like your transaction of 10.11.2026:'), findsOneWidget);
    expect(
      find.descendant(
        of: box,
        matching: find.text('Food · “Weekly shop” · Home'),
      ),
      findsOneWidget,
    );
    // Nothing is filled before the user says so.
    expect(find.widgetWithText(TextField, 'Weekly shop'), findsNothing);

    await scrollIntoReach(tester, find.text('Use these'));
    await tester.tap(find.text('Use these'));
    await tester.pumpAndSettle();
    expect(box, findsNothing);
    expect(find.widgetWithText(TextField, 'Weekly shop'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);

    await save(tester);
    await tester.pumpAndSettle();
    final body = h.sure.createdBodies.single;
    expect(body['category_id'], 'c-food');
    expect(body['merchant_id'], 'm-shop');
    expect(body['name'], 'Weekly shop');
    expect(body['tag_ids'], ['t-home']);
    expect(await h.env.drafts.loadAll(), isEmpty);
  });

  draftTest('issue #95: "Not now" closes the box and fills nothing', (
    tester,
  ) async {
    final h = await openApp(tester, sure: serverWithEarlierShop());
    await h.sync.refresh();
    await tester.pumpAndSettle();
    await walletPayment(h, tester);
    await tester.tap(find.text('Test Shop'));
    await tester.pumpAndSettle();
    final box = find.byKey(const ValueKey('similar-entry'));
    await scrollTo(tester, box);
    await scrollIntoReach(tester, find.text('Not now'));
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(box, findsNothing);
    expect(find.widgetWithText(TextField, 'Weekly shop'), findsNothing);
  });

  draftTest('issue #95: a draft saved from the form gets no proposal', (
    tester,
  ) async {
    final h = await openApp(tester, sure: serverWithEarlierShop());
    await h.sync.refresh();
    await tester.pumpAndSettle();
    await h.env.drafts.create(
      const DraftContent(
        type: EntryType.expense,
        date: '2026-11-18',
        merchantId: 'm-shop',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test Shop'));
    await tester.pumpAndSettle();
    expect(find.text('Merchant (optional)'), findsOneWidget);
    expect(find.byKey(const ValueKey('similar-entry')), findsNothing);
    expect(find.textContaining('Like your entry'), findsNothing);
  });

  draftTest('a draft in another currency shows the amount as a hint only', (
    tester,
  ) async {
    final h = await openApp(tester);
    await walletPayment(h, tester, text: r'$9.99 with Visa');
    await tester.tap(find.text('Test Shop'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '9,99'), findsNothing);
    expect(find.textContaining('The draft says'), findsOneWidget);
  });

  draftTest('settings: switch on, add an app, add a mask with the test box', (
    tester,
  ) async {
    final h = await openApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Payment notifications'));
    await tester.tap(find.text('Payment notifications'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Read payment notifications'));
    await tester.pumpAndSettle();
    expect(h.env.notificationReader.enabled, isTrue);
    expect(find.text('Notification access: not allowed yet'), findsOneWidget);
    await tester.tap(find.text('Open Android settings'));
    expect(h.env.notificationReader.openedAccessSettings, 1);

    await tester.tap(find.text('Add an app'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test Wallet Pay'));
    await tester.pumpAndSettle();
    expect(h.env.notificationReader.watched, [wallet]);

    await tester.tap(find.text('Test Wallet Pay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a mask'));
    await tester.pumpAndSettle();

    // Saving without a pattern says why.
    await scrollTo(tester, find.text('Save mask'));
    await tester.tap(find.text('Save mask'));
    await tester.pumpAndSettle();
    expect(
      find.text('Write at least a title or a text pattern.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Title pattern (optional)'),
      '{merchant}',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Text pattern (optional)'),
      '{amount} with *',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Example title'),
      'Test Cafe',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Example text'),
      '€3.20 with Visa',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Fits.'), findsOneWidget);
    expect(find.textContaining('Test Cafe'), findsWidgets);

    await scrollTo(tester, find.text('Save mask'));
    await tester.tap(find.text('Save mask'));
    await tester.pumpAndSettle();
    final masks = h.notificationReader.masksOf(wallet);
    expect(masks.single.titlePattern, '{merchant}');
    expect(masks.single.textPattern, '{amount} with *');
    expect(find.text('{merchant}  ·  {amount} with *'), findsOneWidget);
  });
}
