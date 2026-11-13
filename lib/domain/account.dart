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
