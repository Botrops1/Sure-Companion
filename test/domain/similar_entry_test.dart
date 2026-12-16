// Issue #95: an earlier entry's category, note and tags for a notification
// draft. Invented data only.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/similar_entry.dart';
import 'package:sure_companion/domain/split_lines.dart';

Entry entry(
  String id, {
  String date = '2026-11-10',
  EntryType type = EntryType.expense,
  int cents = 1250,
  String currency = 'EUR',
  String? categoryId = 'c-food',
  String? merchantId = 'm-shop',
  String? newMerchantName,
  String name = 'Weekly shop',
  List<String> tagIds = const ['t-home'],
  SyncState state = SyncState.synced,
  String? transferGroupId,
  List<SplitLine>? splitLines,
  DateTime? createdAt,
}) => Entry(
  localId: id,
  type: type,
  accountId: 'a1',
  amountCents: cents,
  currency: currency,
  date: date,
  name: name,
  syncState: state,
  attempt: SendAttempt.none,
  createdAt: createdAt ?? DateTime(2026, 11, 10),
  categoryId: categoryId,
  merchantId: merchantId,
  newMerchantName: newMerchantName,
  tagIds: tagIds,
  transferGroupId: transferGroupId,
  splitLines: splitLines,
);

SimilarEntryProposal? propose(
  List<Entry> entries, {
  EntryType type = EntryType.expense,
  String? merchantId = 'm-shop',
  String? newMerchantName,
  int? amountCents = 999,
  String? currency = 'EUR',
  Set<String> categories = const {'c-food', 'c-fun'},
  Set<String> tags = const {'t-home', 't-car'},
}) => similarEntryProposal(
  entries,
  type: type,
  merchantId: merchantId,
  newMerchantName: newMerchantName,
  amountCents: amountCents,
  currency: currency,
  knownCategory: categories.contains,
  knownTag: tags.contains,
  categoryName: (id) => {'c-food': 'Food', 'c-fun': 'Fun'}[id],
  merchantName: (e) => e.merchantId == 'm-shop' ? 'Test Shop' : null,
);

void main() {
  test('same merchant: the newest entry offers category, note and tags', () {
    final p = propose([
      entry('old', date: '2026-10-01', categoryId: 'c-fun', name: 'Old'),
      entry('new', date: '2026-11-10', tagIds: ['t-car']),
      entry('other', date: '2026-11-12', merchantId: 'm-else'),
    ])!;
    expect(p.date, '2026-11-10');
    expect(p.categoryId, 'c-food');
    expect(p.note, 'Weekly shop');
    expect(p.tagIds, ['t-car']);
  });

  test('the same date: the entry made last on the phone wins', () {
    final p = propose([
      entry('a', name: 'First', createdAt: DateTime(2026, 11, 10, 8)),
      entry('b', name: 'Second', createdAt: DateTime(2026, 11, 10, 9)),
    ])!;
    expect(p.note, 'Second');
  });

  test('a merchant not on the server yet matches by name, any case', () {
    final p = propose(
      [entry('a', merchantId: null, newMerchantName: 'Corner Kiosk')],
      merchantId: null,
      newMerchantName: 'corner kiosk ',
    )!;
    expect(p.note, 'Weekly shop');
  });

  test('without a merchant: the same amount and currency', () {
    final list = [
      entry('a', cents: 999, merchantId: null, name: 'Streaming'),
      entry('b', cents: 999, currency: 'USD', name: 'Other currency'),
      entry('c', cents: 1000, name: 'Other amount', date: '2026-11-12'),
    ];
    expect(propose(list, merchantId: null)!.note, 'Streaming');
    expect(propose(list, merchantId: null, amountCents: null), isNull);
  });

  test('the automatic name (merchant or category) is not a note', () {
    final p = propose([entry('a', name: 'Test Shop')])!;
    expect(p.note, isNull);
    expect(p.categoryId, 'c-food');
    expect(propose([entry('b', name: 'food')])!.note, isNull);
  });

  test('gone categories and tags are left out; nothing left: the next '
      'older entry', () {
    final p = propose([
      entry(
        'new',
        date: '2026-11-12',
        categoryId: 'c-gone',
        name: 'Test Shop',
        tagIds: ['t-gone'],
      ),
      entry('old', date: '2026-11-01', name: 'Older note'),
    ])!;
    expect(p.date, '2026-11-01');
    expect(p.note, 'Older note');
  });

  test('a split entry offers no category', () {
    final p = propose([
      entry(
        'a',
        splitLines: const [
          SplitLine(categoryId: 'c-food', cents: 600),
          SplitLine(categoryId: 'c-fun', cents: 650),
        ],
      ),
    ])!;
    expect(p.categoryId, isNull);
    expect(p.note, 'Weekly shop');
  });

  test('other type, transfer halves and entries being deleted never count', () {
    expect(propose([entry('a', type: EntryType.income)]), isNull);
    expect(
      propose([entry('b', type: EntryType.transferOut, transferGroupId: 'g1')]),
      isNull,
    );
    expect(propose([entry('c', state: SyncState.pendingDelete)]), isNull);
    expect(propose([entry('d')], type: EntryType.transferOut), isNull);
  });

  test('nothing similar: null', () {
    expect(propose([]), isNull);
    expect(propose([entry('a', merchantId: 'm-else')]), isNull);
  });
}
