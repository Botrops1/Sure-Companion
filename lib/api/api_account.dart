/// One account from `GET /api/v1/accounts` (Sure v0.7.6 view
/// `accounts/_account.json.jbuilder`). Only the fields the app uses.
library;

class ApiAccount {
  const ApiAccount({
    required this.id,
    required this.name,
    required this.accountType,
    required this.currency,
    required this.status,
    required this.balanceCents,
    this.cashBalanceCents,
    this.subtype,
    this.classification,
  });

  final String id;

  /// Shown on screen only. Never logged.
  final String name;

  /// Sure's account kind in snake case: `depository`, `investment`, `crypto`,
  /// `property`, `vehicle`, `other_asset`, `credit_card`, `loan`,
  /// `other_liability`. Empty if Sure sent none.
  final String accountType;
  final String? subtype;

  /// `asset` or `liability`.
  final String? classification;

  /// ISO code of the account itself (not the family's currency).
  final String currency;

  /// `draft` or `active`. Hidden accounts are not sent at all.
  final String status;

  /// In the currency's minor unit (cents for EUR).
  final int balanceCents;
  final int? cashBalanceCents;

  /// Returns null if [json] is not an account the way Sure v0.7.6 sends it.
  static ApiAccount? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final currency = json['currency'];
    final balance = _wholeNumber(json['balance_cents']);
    if (id is! String || id.isEmpty) return null;
    if (currency is! String || currency.isEmpty) return null;
    if (balance == null) return null;
    final name = json['name'];
    final type = json['account_type'];
    final status = json['status'];
    final subtype = json['subtype'];
    final classification = json['classification'];
    return ApiAccount(
      id: id,
      name: name is String ? name : '',
      accountType: type is String ? type : '',
      subtype: subtype is String ? subtype : null,
      classification: classification is String ? classification : null,
      currency: currency,
      status: status is String ? status : '',
      balanceCents: balance,
      cashBalanceCents: _wholeNumber(json['cash_balance_cents']),
    );
  }

  static int? _wholeNumber(Object? value) {
    if (value is int) return value;
    if (value is double && value == value.truncateToDouble()) {
      return value.toInt();
    }
    return null;
  }
}

/// One page of `GET /api/v1/accounts`.
class AccountsPage {
  const AccountsPage({required this.accounts, required this.totalPages});

  final List<ApiAccount> accounts;
  final int totalPages;

  /// Returns null if [json] does not look like an accounts answer, or if one
  /// account in it is malformed. Never a partial list: a half-read list would
  /// make the other accounts look deleted.
  static AccountsPage? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final list = json['accounts'];
    if (list is! List) return null;
    final accounts = <ApiAccount>[];
    for (final item in list) {
      final account = ApiAccount.fromJson(item);
      if (account == null) return null;
      accounts.add(account);
    }
    final pagination = json['pagination'];
    final pages = pagination is Map<String, dynamic>
        ? pagination['total_pages']
        : null;
    return AccountsPage(
      accounts: accounts,
      totalPages: pages is int && pages >= 1 ? pages : 1,
    );
  }
}
