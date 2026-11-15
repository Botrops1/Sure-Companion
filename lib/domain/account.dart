import 'money.dart';

/// Account kinds that Sure sends (`account_type`) and that the app does NOT
/// offer for the home screen (decision Q17 in docs/open-questions.md).
/// Everything else is offered, including kinds Sure may add later.
const Set<String> hiddenAccountTypes = {
  'investment',
  'crypto',
  'loan',
  'other_liability',
  'credit_card',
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

  /// Chosen for the home screen (local to this phone).
  final bool selected;
  final int sortOrder;

  /// Set when the server stopped listing the account.
  final DateTime? goneOnServerAt;

  Money get balance => Money(balanceCents, currency);
  bool get isGone => goneOnServerAt != null;

  /// May the user pick this account for the home screen?
  bool get isOfferable => !hiddenAccountTypes.contains(accountType);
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
