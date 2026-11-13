import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/shortcuts_repository.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/shortcut.dart';

import '../support/test_database.dart';

ShortcutDraft draft(
  String label, {
  EntryType type = EntryType.expense,
  String? accountId,
  String? toAccountId,
  int? amountCents,
  String? currency,
  String? categoryId,
  String? merchantId,
  String? newMerchantName,
  String? note,
  List<String> tagIds = const [],
}) => ShortcutDraft(
  label: label,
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

void main() {
  late ShortcutsRepository repo;
  late DateTime now;
  setUp(() {
    now = DateTime(2026, 11, 13, 9, 0);
    repo = ShortcutsRepository(memoryHolder(), clock: () => now);
  });

  Future<List<String>> labels() async => [
    for (final s in await repo.loadAll()) s.label,
  ];

  test('starts empty', () async {
    expect(await repo.loadAll(), isEmpty);
  });

  test('a shortcut keeps everything it was given', () async {
    final id = await repo.create(
      draft(
        'Bakery',
        accountId: 'a1',
        categoryId: 'c1',
        merchantId: 'm1',
        note: 'Bread',
        tagIds: ['t1', 't2'],
      ),
    );
    final s = (await repo.loadAll()).single;
    expect(s.id, id);
    expect(s.label, 'Bakery');
    expect(s.type, EntryType.expense);
    expect(s.accountId, 'a1');
    expect(s.categoryId, 'c1');
    expect(s.merchantId, 'm1');
    expect(s.newMerchantName, isNull);
    expect(s.note, 'Bread');
    expect(s.tagIds, ['t1', 't2']);
    expect(s.position, 0);
  });

  test(
    'only the name is needed; a typed merchant and an income work too',
    () async {
      await repo.create(draft('Pay day', type: EntryType.income));
      await repo.create(draft('Kiosk', newMerchantName: 'Corner Kiosk'));
      final list = await repo.loadAll();
      expect(list[0].type, EntryType.income);
      expect(list[0].accountId, isNull);
      expect(list[0].categoryId, isNull);
      expect(list[0].tagIds, isEmpty);
      expect(list[1].newMerchantName, 'Corner Kiosk');
      expect(list[1].merchantId, isNull);
    },
  );

  test('an amount with its currency, and a transfer with both accounts, are '
      'stored and read back', () async {
    await repo.create(
      draft(
        'Coffee',
        accountId: 'a1',
        amountCents: 340,
        currency: 'EUR',
        categoryId: 'c1',
      ),
    );
    await repo.create(
      draft(
        'Rent',
        type: EntryType.transferOut,
        accountId: 'a1',
        toAccountId: 'a2',
        amountCents: 50000,
        currency: 'EUR',
        note: 'Rent',
      ),
    );
    final list = await repo.loadAll();
    expect(list[0].amountCents, 340);
    expect(list[0].currency, 'EUR');
    expect(list[0].toAccountId, isNull);
    expect(list[1].type, EntryType.transferOut);
    expect(list[1].isTransfer, isTrue);
    expect(list[1].accountId, 'a1');
    expect(list[1].toAccountId, 'a2');
    expect(list[1].amountCents, 50000);
    expect(list[1].currency, 'EUR');
    expect(list[1].categoryId, isNull);
  });

  test('changing a shortcut can add and remove the amount', () async {
    final id = await repo.create(draft('A', accountId: 'a1'));
    await repo.update(
      id,
      draft('A', accountId: 'a1', amountCents: 100, currency: 'EUR'),
    );
    expect((await repo.loadAll()).single.amountCents, 100);
    await repo.update(id, draft('A', accountId: 'a1'));
    final s = (await repo.loadAll()).single;
    expect(s.amountCents, isNull);
    expect(s.currency, isNull);
  });

  test('new shortcuts go to the end', () async {
    await repo.create(draft('A'));
    await repo.create(draft('B'));
    await repo.create(draft('C'));
    expect(await labels(), ['A', 'B', 'C']);
    expect([for (final s in await repo.loadAll()) s.position], [0, 1, 2]);
  });

  test(
    'changing a shortcut keeps its place and replaces its content',
    () async {
      await repo.create(draft('A', categoryId: 'c1', tagIds: ['t1']));
      final id = await repo.create(draft('B', categoryId: 'c1'));
      await repo.create(draft('C'));

      final ok = await repo.update(
        id,
        draft('B2', categoryId: 'c2', note: 'x'),
      );
      expect(ok, isTrue);
      final list = await repo.loadAll();
      expect([for (final s in list) s.label], ['A', 'B2', 'C']);
      expect(list[1].categoryId, 'c2');
      expect(list[1].note, 'x');
      expect(list[0].categoryId, 'c1', reason: 'the others are untouched');
      expect(list[0].tagIds, ['t1']);
    },
  );

  test('changing a shortcut that was deleted meanwhile says so and adds '
      'nothing', () async {
    final id = await repo.create(draft('A'));
    await repo.delete(id);
    expect(await repo.update(id, draft('A2')), isFalse);
    expect(await repo.loadAll(), isEmpty);
  });

  test('deleting closes the gap', () async {
    await repo.create(draft('A'));
    final b = await repo.create(draft('B'));
    await repo.create(draft('C'));
    await repo.delete(b);
    expect(await labels(), ['A', 'C']);
    expect([for (final s in await repo.loadAll()) s.position], [0, 1]);
    // The next one is added after C, not in the gap.
    await repo.create(draft('D'));
    expect(await labels(), ['A', 'C', 'D']);
  });

  test('reordering puts the shortcuts in the given order', () async {
    final a = await repo.create(draft('A'));
    final b = await repo.create(draft('B'));
    final c = await repo.create(draft('C'));
    await repo.reorder([c, a, b]);
    expect(await labels(), ['C', 'A', 'B']);
  });

  test(
    'reordering ignores unknown ids and keeps forgotten ones at the end',
    () async {
      final a = await repo.create(draft('A'));
      final b = await repo.create(draft('B'));
      await repo.create(draft('C'));
      await repo.reorder(['no-such-id', b, a]);
      expect(await labels(), ['B', 'A', 'C']);
    },
  );

  test('listeners are told after every change', () async {
    var calls = 0;
    repo.addListener(() => calls++);
    final id = await repo.create(draft('A'));
    await repo.update(id, draft('A2'));
    await repo.reorder([id]);
    await repo.delete(id);
    expect(calls, 4);
  });
}
