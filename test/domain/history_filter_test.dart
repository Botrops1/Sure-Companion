import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/history_filter.dart';
import 'package:sure_companion/domain/transfer.dart';

class _Names implements HistoryNames {
  static const accounts = {'a1': 'Test Wallet', 'a2': 'Test Savings'};
  static const categories = {
    'food': 'Food',
    'cafe': 'Food › Cafe',
    'pay': 'Salary',
  };
  static const parents = {'cafe': 'food'};
  static const merchants = {'m1': 'Corner Shop', 'm2': 'Test Bakery'};
  static const tags = {'t1': 'Holiday', 't2': 'Shared'};

  @override
  String? accountName(String id) => accounts[id];
  @override
  String? categoryLabel(String? id) => categories[id];
  @override
  String? categoryParentId(String? id) => parents[id];
  @override
  String? merchantName(String? id) => merchants[id];
  @override
  String? tagName(String id) => tags[id];
}

int _n = 0;

Entry _entry(
  String name, {
  String account = 'a1',
  int cents = 1000,
  String date = '2026-11-10',
  EntryType type = EntryType.expense,
  String? category,
  String? merchant,
  String? newMerchant,
  List<String> tags = const [],
}) => Entry(
  localId: 'e${_n++}',
  type: type,
  accountId: account,
  amountCents: cents,
  currency: 'EUR',
  date: date,
  name: name,
  syncState: SyncState.synced,
  attempt: SendAttempt.none,
  createdAt: DateTime(2026, 11, 1),
  categoryId: category,
  merchantId: merchant,
  newMerchantName: newMerchant,
  tagIds: tags,
);

ListItem _transfer({
  int cents = 5000,
  String date = '2026-11-10',
  String note = 'Move money',
}) {
  final out = _entry(
    note,
    account: 'a1',
    cents: cents,
    date: date,
    type: EntryType.transferOut,
  );
  final into = _entry(
    note,
    account: 'a2',
    cents: cents,
    date: date,
    type: EntryType.transferIn,
  );
  return ListItem.transfer(
    Transfer(
      'g1',
      out: Entry(
        localId: out.localId,
        type: out.type,
        accountId: out.accountId,
        amountCents: cents,
        currency: 'EUR',
        date: date,
        name: note,
        syncState: SyncState.synced,
        attempt: SendAttempt.none,
        createdAt: DateTime(2026, 11, 1),
        transferGroupId: 'g1',
      ),
      into: Entry(
        localId: into.localId,
        type: into.type,
        accountId: into.accountId,
        amountCents: cents,
        currency: 'EUR',
        date: date,
        name: note,
        syncState: SyncState.synced,
        attempt: SendAttempt.none,
        createdAt: DateTime(2026, 11, 1),
        transferGroupId: 'g1',
      ),
    ),
  );
}

void main() {
  final names = _Names();
  final today = DateTime(2026, 11, 13);
  const current = DatePeriod('2026-11-01', '2026-11-30');

  final bread = ListItem.entry(
    _entry(
      'Bread',
      cents: 350,
      date: '2026-11-12',
      category: 'food',
      merchant: 'm2',
      tags: ['t1'],
    ),
  );
  final latte = ListItem.entry(
    _entry(
      'Latte',
      cents: 420,
      date: '2026-11-12',
      category: 'cafe',
      merchant: 'm1',
    ),
  );
  final pay = ListItem.entry(
    _entry(
      'November pay',
      account: 'a2',
      cents: 250000,
      date: '2026-11-05',
      type: EntryType.income,
      category: 'pay',
      tags: ['t2'],
    ),
  );
  final old = ListItem.entry(
    _entry('Old thing', cents: 1250, date: '2026-10-20'),
  );
  final move = _transfer();
  final all = [bread, latte, pay, old, move];

  List<ListItem> run(HistoryFilter f) =>
      f.apply(all, names, today: today, current: current);

  group('HistoryFilter', () {
    test('no restriction keeps everything, in order', () {
      expect(HistoryFilter.none.isActive, isFalse);
      expect(run(HistoryFilter.none), all);
    });

    test('accounts: several at once; a transfer matches either of its '
        'accounts', () {
      expect(run(const HistoryFilter(accountIds: {'a2'})), [pay, move]);
      expect(run(const HistoryFilter(accountIds: {'a1', 'a2'})), all);
    });

    test('category: choosing a parent also finds its subcategories; '
        'transfers have none', () {
      expect(run(const HistoryFilter(categoryIds: {'food'})), [bread, latte]);
      expect(run(const HistoryFilter(categoryIds: {'cafe'})), [latte]);
      expect(run(const HistoryFilter(categoryIds: {'cafe', 'pay'})), [
        latte,
        pay,
      ]);
    });

    test('merchant and tag: any of the chosen ones', () {
      expect(run(const HistoryFilter(merchantIds: {'m1', 'm2'})), [
        bread,
        latte,
      ]);
      expect(run(const HistoryFilter(tagIds: {'t1', 't2'})), [bread, pay]);
      expect(run(const HistoryFilter(tagIds: {'t2'})), [pay]);
    });

    test('the filters of different kinds all have to fit', () {
      expect(
        run(
          const HistoryFilter(
            categoryIds: {'food'},
            merchantIds: {'m1'},
            accountIds: {'a1'},
          ),
        ),
        [latte],
      );
    });

    test('type: expense, income, transfer', () {
      expect(run(const HistoryFilter(kind: HistoryKind.income)), [pay]);
      expect(run(const HistoryFilter(kind: HistoryKind.transfer)), [move]);
      expect(run(const HistoryFilter(kind: HistoryKind.expense)), [
        bread,
        latte,
        old,
      ]);
    });

    test('amount: at least, at most, a range (both ends included)', () {
      expect(run(const HistoryFilter(minCents: 420)), [latte, pay, old, move]);
      expect(run(const HistoryFilter(maxCents: 420)), [bread, latte]);
      expect(run(const HistoryFilter(minCents: 350, maxCents: 1250)), [
        bread,
        latte,
        old,
      ]);
      expect(run(const HistoryFilter(minCents: 5000, maxCents: 5000)), [move]);
    });

    test(
      'the amount is compared without its sign: an expense of 3,50 is 350',
      () {
        expect(run(const HistoryFilter(minCents: 300, maxCents: 400)), [bread]);
      },
    );

    test('period presets', () {
      expect(run(const HistoryFilter(dates: DatePreset.last7)), [
        bread,
        latte,
        move,
      ]); // 7 to 13 November
      expect(run(const HistoryFilter(dates: DatePreset.thisPeriod)), [
        bread,
        latte,
        pay,
        move,
      ]);
      expect(run(const HistoryFilter(dates: DatePreset.lastPeriod)), [old]);
      expect(run(const HistoryFilter(dates: DatePreset.last30)), [
        bread,
        latte,
        pay,
        old,
        move,
      ]); // 15 October to 13 November
    });

    test('custom period: both ends, one end, none', () {
      const both = HistoryFilter(
        dates: DatePreset.custom,
        customStart: '2026-11-05',
        customEnd: '2026-11-10',
      );
      expect(run(both), [pay, move]);
      expect(
        run(
          const HistoryFilter(
            dates: DatePreset.custom,
            customStart: '2026-11-11',
          ),
        ),
        [bread, latte],
      );
      expect(
        run(
          const HistoryFilter(
            dates: DatePreset.custom,
            customEnd: '2026-10-31',
          ),
        ),
        [old],
      );
      // A custom period with no date set is no restriction at all.
      const empty = HistoryFilter(dates: DatePreset.custom);
      expect(empty.isActive, isFalse);
      expect(run(empty), all);
    });

    test('text: any case, every word has to be found somewhere on the '
        'line', () {
      expect(run(const HistoryFilter(text: 'bread')), [bread]);
      expect(run(const HistoryFilter(text: 'BREAD')), [bread]);
      // Category, merchant, tag and account names count too.
      expect(run(const HistoryFilter(text: 'cafe')), [latte]);
      expect(run(const HistoryFilter(text: 'corner')), [latte]);
      expect(run(const HistoryFilter(text: 'holiday')), [bread]);
      expect(run(const HistoryFilter(text: 'savings')), [pay, move]);
      expect(run(const HistoryFilter(text: 'food bakery')), [bread]);
      expect(run(const HistoryFilter(text: 'food zzz')), isEmpty);
      expect(run(const HistoryFilter(text: '   ')), all);
      expect(run(const HistoryFilter(text: 'move')), [move]);
    });

    test('the text finds a merchant that is not created on the server yet', () {
      final fresh = ListItem.entry(_entry('Snack', newMerchant: 'Kiosk Nine'));
      expect(
        const HistoryFilter(text: 'kiosk')
            .apply([fresh, bread], names, today: today, current: current),
        [fresh],
      );
    });

    test('activeCount counts each restriction once', () {
      expect(
        const HistoryFilter(
          accountIds: {'a1', 'a2'},
          text: 'x',
          minCents: 1,
          maxCents: 5,
          kind: HistoryKind.income,
          dates: DatePreset.last7,
          tagIds: {'t1'},
        ).activeCount,
        6,
      );
    });

    test('copyWith can set a value back to null', () {
      final f = const HistoryFilter(
        minCents: 5,
        kind: HistoryKind.income,
      ).copyWith(minCents: null, kind: null);
      expect(f.minCents, isNull);
      expect(f.kind, isNull);
      expect(f.isActive, isFalse);
    });
  });

  group('sortHistory', () {
    final a = ListItem.entry(_entry('A', cents: 500, date: '2026-11-03'));
    final b = ListItem.entry(_entry('B', cents: 900, date: '2026-11-03'));
    final c = ListItem.entry(_entry('C', cents: 500, date: '2026-11-09'));
    // The history comes newest day first.
    final input = [c, a, b];

    test('newest keeps the order of the history', () {
      expect(sortHistory(input, HistorySort.newest), input);
    });

    test('oldest first; a day keeps its own order', () {
      expect(sortHistory(input, HistorySort.oldest), [a, b, c]);
    });

    test('largest first; the same amount: newer date first', () {
      expect(sortHistory(input, HistorySort.largest), [b, c, a]);
    });

    test('smallest first; the same amount: newer date first', () {
      expect(sortHistory(input, HistorySort.smallest), [c, a, b]);
    });

    test('does not change the list it was given', () {
      final copy = [...input];
      sortHistory(input, HistorySort.largest);
      expect(input, copy);
    });
  });

  group('historyChoices', () {
    test('only what the loaded lines use, parents included, by name', () {
      final c = historyChoices(all, names);
      expect(c.categories.map((x) => x.label), [
        'Food',
        'Food › Cafe',
        'Salary',
      ]);
      expect(c.merchants.map((x) => x.label), ['Corner Shop', 'Test Bakery']);
      expect(c.tags.map((x) => x.label), ['Holiday', 'Shared']);
      expect(historyChoices([old, move], names).merchants, isEmpty);
    });
  });
}
