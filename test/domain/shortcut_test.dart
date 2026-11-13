import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/shortcut.dart';

Shortcut shortcut({
  String? accountId = 'a1',
  String? toAccountId,
  int? amountCents,
  String? currency,
  String? categoryId = 'c1',
  String? merchantId = 'm1',
  String? newMerchantName,
  String? note = 'Bread',
  List<String> tagIds = const ['t1', 't2'],
  EntryType type = EntryType.expense,
}) => Shortcut(
  id: 's1',
  label: 'Bakery',
  position: 0,
  type: type,
  accountId: accountId,
  toAccountId: toAccountId,
  amountCents: amountCents,
  currency: currency,
  categoryId: categoryId,
  merchantId: merchantId,
  newMerchantName: newMerchantName,
  note: note,
  tagIds: tagIds,
);

/// Everything exists, except what is named.
ShortcutLookups lookups({
  Set<String> goneAccounts = const {},
  Set<String> goneCategories = const {},
  Set<String> goneMerchants = const {},
  Set<String> goneTags = const {},
}) => ShortcutLookups(
  accountUsable: (id) => !goneAccounts.contains(id),
  categoryUsable: (id) => !goneCategories.contains(id),
  merchantUsable: (id) => !goneMerchants.contains(id),
  tagUsable: (id) => !goneTags.contains(id),
);

void main() {
  group('cleanShortcutLabel', () {
    test('trims, collapses spaces, and refuses an empty name', () {
      expect(cleanShortcutLabel('  Corner   shop '), 'Corner shop');
      expect(cleanShortcutLabel('   '), isNull);
      expect(cleanShortcutLabel(''), isNull);
    });

    test('keeps at most $maxShortcutLabelLength characters', () {
      final cleaned = cleanShortcutLabel('x' * 80)!;
      expect(cleaned.length, maxShortcutLabelLength);
    });
  });

  group('checkShortcut: what is gone', () {
    test('nothing is gone when everything exists', () {
      expect(checkShortcut(shortcut(), lookups()).any, isFalse);
    });

    test('a deleted category is found (plan 14, M8 step 3)', () {
      final p = checkShortcut(shortcut(), lookups(goneCategories: {'c1'}));
      expect(p.category, isTrue);
      expect(p.account, isFalse);
      expect(p.merchant, isFalse);
      expect(p.tagIds, isEmpty);
      expect(p.any, isTrue);
    });

    test('a gone account, merchant and tags are found one by one', () {
      final p = checkShortcut(
        shortcut(),
        lookups(goneAccounts: {'a1'}, goneMerchants: {'m1'}, goneTags: {'t2'}),
      );
      expect(p.account, isTrue);
      expect(p.merchant, isTrue);
      expect(p.category, isFalse);
      expect(p.tagIds, ['t2']);
    });

    test('a part the shortcut does not hold is never a problem', () {
      final bare = shortcut(
        accountId: null,
        categoryId: null,
        merchantId: null,
        note: null,
        tagIds: const [],
      );
      // Even if the phone knew nothing at all.
      final nothing = ShortcutLookups(
        accountUsable: (_) => false,
        categoryUsable: (_) => false,
        merchantUsable: (_) => false,
        tagUsable: (_) => false,
      );
      expect(checkShortcut(bare, nothing).any, isFalse);
    });

    test(
      'a typed merchant that the server does not have yet is no problem',
      () {
        final typed = shortcut(
          merchantId: null,
          newMerchantName: 'Corner Kiosk',
        );
        expect(checkShortcut(typed, lookups()).any, isFalse);
      },
    );
  });

  group('prefillOf: what the form starts with', () {
    test('everything the shortcut holds, when nothing is gone', () {
      final p = prefillOf(shortcut(), ShortcutProblems.none);
      expect(p.type, EntryType.expense);
      expect(p.accountId, 'a1');
      expect(p.categoryId, 'c1');
      expect(p.merchantId, 'm1');
      expect(p.newMerchantName, isNull);
      expect(p.note, 'Bread');
      expect(p.tagIds, ['t1', 't2']);
    });

    test('an income shortcut makes an income', () {
      final p = prefillOf(
        shortcut(type: EntryType.income),
        ShortcutProblems.none,
      );
      expect(p.type, EntryType.income);
    });

    test('"use anyway" leaves out what is gone and keeps the rest', () {
      final s = shortcut();
      final problems = checkShortcut(
        s,
        lookups(goneCategories: {'c1'}, goneAccounts: {'a1'}, goneTags: {'t1'}),
      );
      final p = prefillOf(s, problems);
      expect(p.categoryId, isNull);
      expect(p.accountId, isNull);
      expect(p.tagIds, ['t2']);
      expect(p.merchantId, 'm1');
      expect(p.note, 'Bread');
    });

    test('a gone merchant is left out', () {
      final s = shortcut();
      final p = prefillOf(s, checkShortcut(s, lookups(goneMerchants: {'m1'})));
      expect(p.merchantId, isNull);
      expect(p.newMerchantName, isNull);
    });

    test('a typed merchant is handed on to be made by the sync', () {
      final p = prefillOf(
        shortcut(merchantId: null, newMerchantName: 'Corner Kiosk'),
        ShortcutProblems.none,
        existingMerchantId: (_) => null,
      );
      expect(p.merchantId, isNull);
      expect(p.newMerchantName, 'Corner Kiosk');
    });

    test('a typed merchant that exists by now is used by its id, never made '
        'a second time', () {
      final p = prefillOf(
        shortcut(merchantId: null, newMerchantName: 'Corner Kiosk'),
        ShortcutProblems.none,
        existingMerchantId: (name) => name == 'Corner Kiosk' ? 'm9' : null,
      );
      expect(p.merchantId, 'm9');
      expect(p.newMerchantName, isNull);
    });
  });

  group(
    'amount: only with an account, only in the currency it was typed in',
    () {
      final withAmount = shortcut(amountCents: 340, currency: 'EUR');

      test('the amount is prefilled when the account is there with that '
          'currency', () {
        final p = prefillOf(
          withAmount,
          ShortcutProblems.none,
          currencyOfAccount: (id) => 'EUR',
        );
        expect(p.amountCents, 340);
      });

      test(
        'a number is never read in another currency than it was typed in',
        () {
          final p = prefillOf(
            withAmount,
            ShortcutProblems.none,
            currencyOfAccount: (id) => 'USD',
          );
          expect(p.amountCents, isNull);
          expect(p.accountId, 'a1', reason: 'the rest is still prefilled');
        },
      );

      test('an account the phone does not know has no currency: no amount', () {
        final p = prefillOf(
          withAmount,
          ShortcutProblems.none,
          currencyOfAccount: (id) => null,
        );
        expect(p.amountCents, isNull);
      });

      test('"use anyway" with the account gone leaves the amount out too', () {
        final problems = checkShortcut(
          withAmount,
          lookups(goneAccounts: {'a1'}),
        );
        final p = prefillOf(
          withAmount,
          problems,
          currencyOfAccount: (id) => 'EUR',
        );
        expect(p.accountId, isNull);
        expect(p.amountCents, isNull);
      });

      test('without an account there is no amount', () {
        final p = prefillOf(
          shortcut(accountId: null, amountCents: 340, currency: 'EUR'),
          ShortcutProblems.none,
          currencyOfAccount: (id) => 'EUR',
        );
        expect(p.amountCents, isNull);
      });

      test('no amount saved, no amount prefilled', () {
        expect(
          prefillOf(shortcut(), ShortcutProblems.none).amountCents,
          isNull,
        );
      });
    },
  );

  group('transfer shortcuts', () {
    Shortcut transfer({String? to = 'a2', int? amount = 5000}) => shortcut(
      type: EntryType.transferOut,
      toAccountId: to,
      amountCents: amount,
      currency: amount == null ? null : 'EUR',
      // A transfer has none of these, whatever an old row might hold.
      categoryId: 'c1',
      merchantId: 'm1',
      tagIds: const ['t1'],
    );

    test('it is a transfer', () {
      expect(transfer().isTransfer, isTrue);
      expect(shortcut().isTransfer, isFalse);
      expect(shortcut(type: EntryType.income).isTransfer, isFalse);
    });

    test('the form gets both accounts, the amount and the note, and no '
        'category, merchant or tags', () {
      final p = prefillOf(
        transfer(),
        ShortcutProblems.none,
        currencyOfAccount: (id) => 'EUR',
      );
      expect(p.type, EntryType.transferOut);
      expect(p.accountId, 'a1');
      expect(p.toAccountId, 'a2');
      expect(p.amountCents, 5000);
      expect(p.note, 'Bread');
      expect(p.categoryId, isNull);
      expect(p.merchantId, isNull);
      expect(p.newMerchantName, isNull);
      expect(p.tagIds, isEmpty);
    });

    test('a gone second account is found and left out by "use anyway"', () {
      final t = transfer();
      final problems = checkShortcut(t, lookups(goneAccounts: {'a2'}));
      expect(problems.toAccount, isTrue);
      expect(problems.account, isFalse);
      expect(problems.any, isTrue);
      final p = prefillOf(t, problems);
      expect(p.toAccountId, isNull);
      expect(p.accountId, 'a1');
    });

    test('a gone first account takes the amount with it, not the second '
        'account', () {
      final t = transfer();
      final problems = checkShortcut(t, lookups(goneAccounts: {'a1'}));
      final p = prefillOf(t, problems, currencyOfAccount: (id) => 'EUR');
      expect(p.accountId, isNull);
      expect(p.amountCents, isNull);
      expect(p.toAccountId, 'a2');
    });

    test('toDraft keeps the second account and the amount', () {
      final d = transfer().toDraft();
      expect(d.type, EntryType.transferOut);
      expect(d.toAccountId, 'a2');
      expect(d.amountCents, 5000);
      expect(d.currency, 'EUR');
    });
  });

  test('toDraft keeps every field', () {
    final draft = shortcut(newMerchantName: 'X', merchantId: null).toDraft();
    expect(draft.label, 'Bakery');
    expect(draft.accountId, 'a1');
    expect(draft.categoryId, 'c1');
    expect(draft.newMerchantName, 'X');
    expect(draft.note, 'Bread');
    expect(draft.tagIds, ['t1', 't2']);
  });
}
