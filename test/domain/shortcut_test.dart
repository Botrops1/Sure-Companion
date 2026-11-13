import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/shortcut.dart';

Shortcut shortcut({
  String? accountId = 'a1',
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
