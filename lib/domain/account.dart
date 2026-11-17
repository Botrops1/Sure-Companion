import 'money.dart';

/// Account kinds that Sure sends (`account_type`) and that the app does NOT
/// offer for the home screen (decision Q17 in docs/open-questions.md).
/// Everything else is offered, including kinds Sure may add later.
const Set<String> hiddenAccountTypes = {
  'investment',
  'crypto',
  'loan',
  'other_liability',
};

/// An account as the screens see it. Built by `AccountsRepository`.
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.accountType,
    required this.currency,
    required this.balanceCents,
    required this.fetchedAt,
    required this.selected,
    required this.sortOrder,
    this.showOnHome = true,
    this.subtype,
    this.goneOnServerAt,
  });

  final String id;

  /// For display only. Never logged.
  final String name;
  final String accountType;
  final String? subtype;
  final String currency;
  final int balanceCents;

  /// When the server last confirmed this balance.
  final DateTime fetchedAt;

  /// Added to the app (local to this phone): offered in the entry form,
  /// transfers, shortcuts and the history filter.
  final bool selected;

  /// Also listed on the home screen (issue #42). Only meaningful while
  /// [selected] is true.
  final bool showOnHome;
  final int sortOrder;

  /// Set when the server stopped listing the account.
  final DateTime? goneOnServerAt;

  Money get balance => Money(balanceCents, currency);
  bool get isGone => goneOnServerAt != null;

  /// May the user add this account to the app?
  bool get isOfferable => !hiddenAccountTypes.contains(accountType);
}

/// The order of the account kinds in the list of accounts that can still be
/// added (issue #42). Kinds that are not listed (ones Sure may add later) come
/// after these, alphabetically.
const List<String> accountTypeOrder = [
  'depository',
  'credit_card',
  'other_asset',
  'property',
  'vehicle',
];

/// By kind (in [accountTypeOrder]), then by name, ignoring case.
int compareAccountsByTypeThenName(Account a, Account b) {
  int rank(Account x) {
    final i = accountTypeOrder.indexOf(x.accountType);
    return i < 0 ? accountTypeOrder.length : i;
  }

  final byKind = rank(a).compareTo(rank(b));
  if (byKind != 0) return byKind;
  if (rank(a) == accountTypeOrder.length && a.accountType != b.accountType) {
    return a.accountType.compareTo(b.accountType);
  }
  return a.name.toLowerCase().compareTo(b.name.toLowerCase());
}

/// All chosen accounts of one currency, in the user's order, with their total
/// (issue #29: the home screen shows one card per currency).
class AccountGroup {
  const AccountGroup({
    required this.currency,
    required this.accounts,
    required this.total,
  });

  final String currency;
  final List<Account> accounts;

  /// The sum of the balances of the accounts the server still lists, or null
  /// when every account of the group is gone (then there is nothing to add up).
  final Money? total;
}

/// Groups [accounts] by currency. The groups come in the order in which each
/// currency first appears in [accounts], and the accounts keep their order
/// inside a group, so the user's own order decides everything. An account the
/// server stopped listing stays in its group but is left out of the total.
List<AccountGroup> groupAccountsByCurrency(List<Account> accounts) {
  final byCurrency = <String, List<Account>>{};
  for (final account in accounts) {
    byCurrency.putIfAbsent(account.currency, () => []).add(account);
  }
  return [
    for (final entry in byCurrency.entries)
      AccountGroup(
        currency: entry.key,
        accounts: entry.value,
        total: entry.value.every((a) => a.isGone)
            ? null
            : Money(
                entry.value
                    .where((a) => !a.isGone)
                    .fold(0, (sum, a) => sum + a.balanceCents),
                entry.key,
              ),
      ),
  ];
}
