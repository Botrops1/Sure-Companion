import 'category.dart';
import 'date_period.dart';
import 'entry.dart';

/// The two rings of the monthly stats (issue #106).
enum StatsSide { expense, income }

/// One slice of a ring: a top-level category (its subcategories counted in),
/// "no category", or a category the phone does not know.
class StatsSlice {
  const StatsSlice({required this.categoryId, required this.cents});

  /// The top-level category, or null for entries without a category.
  final String? categoryId;

  /// Always above zero.
  final int cents;

  /// A stable key for the slice and its row in the list.
  String get key => categoryId ?? '';
}

/// A month's income and expenses by category, for the accounts on the home
/// screen, in one currency (issue #106).
class MonthStats {
  const MonthStats({
    required this.currency,
    this.expenses = const [],
    this.incomes = const [],
    this.otherCurrencyCount = 0,
  });

  /// The currency every amount here is in (the family's main currency).
  final String currency;

  /// Largest first.
  final List<StatsSlice> expenses;

  /// Largest first.
  final List<StatsSlice> incomes;

  /// How many entries would count but are in another currency, so they are
  /// left out (several currencies: issue #105).
  final int otherCurrencyCount;

  int get expenseCents => _sum(expenses);
  int get incomeCents => _sum(incomes);

  /// Income minus expenses; below zero when more went out than came in.
  int get differenceCents => incomeCents - expenseCents;

  bool get isEmpty => expenses.isEmpty && incomes.isEmpty;

  List<StatsSlice> slicesOf(StatsSide side) =>
      side == StatsSide.expense ? expenses : incomes;

  int totalOf(StatsSide side) =>
      side == StatsSide.expense ? expenseCents : incomeCents;

  static int _sum(List<StatsSlice> slices) =>
      slices.fold(0, (sum, s) => sum + s.cents);
}

/// Sure's kinds that its budgets and reports leave out (Sure v0.7.6
/// `Transaction::BUDGET_EXCLUDED_KINDS`): moving money between one's own
/// accounts, credit card payments and one-time entries.
const Set<String> statsLeftOutKinds = {
  'funds_movement',
  'cc_payment',
  'one_time',
};

/// Sure's kinds that its reports count as an expense whatever the sign: a
/// payment to a loan, and money put into an investment account (Sure's
/// default family setting; the API does not say when a family turned it off).
const Set<String> statsExpenseKinds = {
  'loan_payment',
  'investment_contribution',
};

/// Which ring [entry] counts in, or null when it does not count. Follows the
/// rules of Sure's own reports (issue #106, decision Q37):
/// - an entry Sure marks excluded does not count, except a split made on the
///   phone (Sure marks the original of every split excluded; the phone keeps
///   the split as one entry with its parts);
/// - the kinds in [statsLeftOutKinds] do not count, the ones in
///   [statsExpenseKinds] are expenses;
/// - a transfer made on the phone does not count, nor one made in the web
///   app whose kind is not known yet (stored before version 14);
/// - everything else counts as what it is: an expense or an income.
StatsSide? statsSideOf(Entry entry) {
  if (entry.excluded && entry.splitLines == null) return null;
  final kind = entry.kind;
  if (kind != null && statsLeftOutKinds.contains(kind)) return null;
  if (kind != null && statsExpenseKinds.contains(kind)) {
    return StatsSide.expense;
  }
  if (entry.type.isTransfer) return null;
  if (kind == null && entry.readOnlyReason == EntryReadOnly.webTransfer) {
    return null;
  }
  return entry.type == EntryType.income ? StatsSide.income : StatsSide.expense;
}

/// The stats of [month] (issue #106). [entries] may hold more than the month:
/// only entries dated in [month] and up to [today] (`yyyy-MM-dd`; a planned
/// entry has not happened yet), of [accountIds] (the accounts on the home
/// screen), count. Entries about to be deleted do not count. A split made on
/// the phone counts with each part in its own category. A subcategory counts
/// in its parent's slice ([categoryOf] knows the parents).
MonthStats computeMonthStats({
  required Iterable<Entry> entries,
  required DatePeriod month,
  required String today,
  required Set<String> accountIds,
  required String currency,
  required EntryCategory? Function(String id) categoryOf,
}) {
  final expenses = <String?, int>{};
  final incomes = <String?, int>{};
  var otherCurrency = 0;

  String? topOf(String? categoryId) {
    if (categoryId == null) return null;
    return categoryOf(categoryId)?.parentId ?? categoryId;
  }

  for (final entry in entries) {
    if (!month.contains(entry.date) || entry.date.compareTo(today) > 0) {
      continue;
    }
    if (!accountIds.contains(entry.accountId)) continue;
    if (entry.syncState == SyncState.pendingDelete) continue;
    final side = statsSideOf(entry);
    if (side == null) continue;
    if (entry.currency != currency) {
      otherCurrency++;
      continue;
    }
    final target = side == StatsSide.expense ? expenses : incomes;
    final lines = entry.splitLines;
    if (lines != null) {
      for (final line in lines) {
        final key = topOf(line.categoryId);
        target[key] = (target[key] ?? 0) + line.cents;
      }
    } else {
      final key = topOf(entry.categoryId);
      target[key] = (target[key] ?? 0) + entry.amountCents;
    }
  }

  List<StatsSlice> slices(Map<String?, int> sums) {
    final list = [
      for (final e in sums.entries)
        if (e.value > 0) StatsSlice(categoryId: e.key, cents: e.value),
    ];
    // Largest first; the same order every time for equal amounts.
    list.sort((a, b) {
      final byAmount = b.cents.compareTo(a.cents);
      return byAmount != 0 ? byAmount : a.key.compareTo(b.key);
    });
    return list;
  }

  return MonthStats(
    currency: currency,
    expenses: slices(expenses),
    incomes: slices(incomes),
    otherCurrencyCount: otherCurrency,
  );
}
