// Issue #106: what the monthly stats count, rule by rule (decision Q38).
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/category.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/month_stats.dart';
import 'package:sure_companion/domain/split_lines.dart';

const _december = DatePeriod('2026-12-01', '2026-12-31');

const _categories = {
  'food': EntryCategory(id: 'food', name: 'Food'),
  'bakery': EntryCategory(
    id: 'bakery',
    name: 'Bakery',
    parentId: 'food',
    parentName: 'Food',
  ),
  'home': EntryCategory(id: 'home', name: 'Home'),
  'pay': EntryCategory(id: 'pay', name: 'Pay'),
};

var _next = 0;

Entry _entry({
  EntryType type = EntryType.expense,
  int cents = 1250,
  String currency = 'EUR',
  String date = '2026-12-10',
  String account = 'a1',
  String? category = 'food',
  String? kind,
  bool excluded = false,
  String? readOnly,
  String? transferGroup,
  SyncState state = SyncState.synced,
  List<SplitLine>? splits,
}) => Entry(
  localId: 'e-${_next++}',
  type: type,
  accountId: account,
  amountCents: cents,
  currency: currency,
  date: date,
  name: 'Test',
  syncState: state,
  attempt: SendAttempt.none,
  createdAt: DateTime.utc(2026, 12, 10),
  categoryId: category,
  kind: kind,
  excluded: excluded,
  readOnlyReason: readOnly,
  transferGroupId: transferGroup,
  splitLines: splits,
);

MonthStats _stats(
  List<Entry> entries, {
  Set<String> accounts = const {'a1'},
  String today = '2026-12-17',
}) => computeMonthStats(
  entries: entries,
  month: _december,
  today: today,
  accountIds: accounts,
  currency: 'EUR',
  categoryOf: (id) => _categories[id],
);

void main() {
  test('expenses and incomes go into their own ring; the difference is '
      'income minus expenses', () {
    final stats = _stats([
      _entry(cents: 1250),
      _entry(cents: 750, category: 'home'),
      _entry(type: EntryType.income, cents: 300000, category: 'pay'),
    ]);
    expect(stats.expenseCents, 2000);
    expect(stats.incomeCents, 300000);
    expect(stats.differenceCents, 298000);
    expect(stats.expenses.map((s) => s.categoryId), ['food', 'home']);
    expect(stats.incomes.single.categoryId, 'pay');
  });

  test('slices are largest first, and equal ones in a fixed order', () {
    final stats = _stats([
      _entry(cents: 100, category: 'home'),
      _entry(cents: 900, category: 'food'),
      _entry(cents: 100, category: null),
    ]);
    expect(stats.expenses.map((s) => s.key), ['food', '', 'home']);
  });

  test('a subcategory counts in its parent\'s slice', () {
    final stats = _stats([
      _entry(cents: 1000, category: 'food'),
      _entry(cents: 250, category: 'bakery'),
    ]);
    expect(stats.expenses.single.categoryId, 'food');
    expect(stats.expenses.single.cents, 1250);
  });

  test('entries without a category form one slice; an unknown category '
      'keeps its own slice', () {
    final stats = _stats([
      _entry(cents: 100, category: null),
      _entry(cents: 200, category: null),
      _entry(cents: 50, category: 'not-on-phone'),
    ]);
    expect(stats.expenses.first.categoryId, isNull);
    expect(stats.expenses.first.cents, 300);
    expect(stats.expenses.last.categoryId, 'not-on-phone');
  });

  test('only the calendar month counts, and nothing after today', () {
    final stats = _stats([
      _entry(cents: 1, date: '2026-11-30'),
      _entry(cents: 2, date: '2026-12-01'),
      _entry(cents: 4, date: '2026-12-17'),
      _entry(cents: 8, date: '2026-12-18'),
      _entry(cents: 16, date: '2027-01-01'),
    ]);
    expect(stats.expenseCents, 6);
  });

  test('only the accounts on the home screen count', () {
    final stats = _stats(
      [
        _entry(cents: 100, account: 'a1'),
        _entry(cents: 200, account: 'a2'),
        _entry(cents: 400, account: 'a3'),
      ],
      accounts: {'a1', 'a3'},
    );
    expect(stats.expenseCents, 500);
  });

  test('entries still waiting to be sent count; one about to be deleted '
      'does not', () {
    final stats = _stats([
      _entry(cents: 100, state: SyncState.pendingCreate),
      _entry(cents: 200, state: SyncState.pendingUpdate),
      _entry(cents: 400, state: SyncState.needsAttention),
      _entry(cents: 800, state: SyncState.pendingDelete),
    ]);
    expect(stats.expenseCents, 700);
  });

  test('transfers between own accounts, credit card payments and one-time '
      'entries are left out, like in Sure\'s reports', () {
    final stats = _stats([
      _entry(cents: 1, kind: 'funds_movement', readOnly: 'web_transfer'),
      _entry(cents: 2, kind: 'cc_payment', readOnly: 'web_transfer'),
      _entry(cents: 4, kind: 'one_time'),
      _entry(cents: 8, kind: 'standard'),
    ]);
    expect(stats.expenseCents, 8);
  });

  test('a loan payment and an investment contribution are expenses, '
      'whatever direction the entry has', () {
    final stats = _stats([
      _entry(cents: 100, kind: 'loan_payment', readOnly: 'web_transfer'),
      _entry(
        type: EntryType.income,
        cents: 200,
        kind: 'investment_contribution',
        readOnly: 'web_transfer',
      ),
    ]);
    expect(stats.expenseCents, 300);
    expect(stats.incomeCents, 0);
  });

  test('a transfer made on the phone is left out, unless Sure says it is a '
      'loan payment', () {
    final stats = _stats([
      _entry(type: EntryType.transferOut, cents: 1, transferGroup: 'g1'),
      _entry(type: EntryType.transferIn, cents: 1, transferGroup: 'g1'),
      _entry(
        type: EntryType.transferOut,
        cents: 100,
        transferGroup: 'g2',
        kind: 'loan_payment',
      ),
      _entry(
        type: EntryType.transferIn,
        cents: 100,
        transferGroup: 'g2',
        kind: 'funds_movement',
      ),
    ]);
    expect(stats.expenseCents, 100);
    expect(stats.incomeCents, 0);
  });

  test('a web transfer stored before its kind was known is left out', () {
    final stats = _stats([_entry(cents: 100, readOnly: 'web_transfer')]);
    expect(stats.isEmpty, isTrue);
  });

  test('an excluded entry is left out: also the original of a split made in '
      'the web app, whose parts count', () {
    final stats = _stats([
      _entry(cents: 1000, excluded: true, readOnly: 'split'),
      _entry(cents: 600, category: 'food', readOnly: 'split'),
      _entry(cents: 400, category: 'home', readOnly: 'split'),
    ]);
    expect(stats.expenseCents, 1000);
    expect(stats.expenses.map((s) => s.categoryId), ['food', 'home']);
  });

  test('a split made on the phone counts with each part in its category, '
      'also after Sure marked the original excluded', () {
    final split = [
      const SplitLine(categoryId: 'bakery', cents: 700),
      const SplitLine(categoryId: 'home', cents: 300),
    ];
    final stats = _stats([
      _entry(cents: 1000, splits: split, state: SyncState.pendingCreate),
      _entry(cents: 1000, splits: split, excluded: true, readOnly: 'split'),
    ]);
    expect(stats.expenseCents, 2000);
    expect(stats.expenses.first.categoryId, 'food');
    expect(stats.expenses.first.cents, 1400);
    expect(stats.expenses.last.cents, 600);
  });

  test('entries in another currency are left out and counted for the note', () {
    final stats = _stats([
      _entry(cents: 100),
      _entry(cents: 200, currency: 'USD'),
      _entry(type: EntryType.income, cents: 400, currency: 'GBP'),
      _entry(cents: 800, currency: 'USD', kind: 'funds_movement'),
    ]);
    expect(stats.expenseCents, 100);
    expect(stats.incomeCents, 0);
    expect(stats.otherCurrencyCount, 2, reason: 'a transfer is not counted');
  });

  test('a month without entries is empty', () {
    final stats = _stats(const []);
    expect(stats.isEmpty, isTrue);
    expect(stats.differenceCents, 0);
  });
}
