/// Creating a transaction and reading the answer (Sure v0.7.6:
/// `Api::V1::TransactionsController#create`, view
/// `transactions/_transaction.json.jbuilder`).
library;

import 'dart:convert';

/// Everything the app sends to create one transaction (plan 5.3 and the table
/// "Other verified details" in plan 1).
class NewTransactionRequest {
  const NewTransactionRequest({
    required this.accountId,
    required this.externalId,
    required this.date,
    required this.amountText,
    required this.currency,
    required this.income,
    required this.name,
    this.categoryId,
  });

  final String accountId;

  /// The entry's local UUID: Sure answers a repeat of the same id with the
  /// existing transaction instead of creating a second one (plan 1 Q7).
  final String externalId;

  /// `yyyy-MM-dd`.
  final String date;

  /// Positive decimal text such as `12.50`, from `Money.toDecimalString()`. Text,
  /// not a JSON number, so no `double` is involved on our side.
  final String amountText;

  /// The account's own currency. Without it Sure would use the family's.
  final String currency;

  /// Sent as `nature`: without it Sure takes the sign as given (plan 1).
  final bool income;
  final String name;
  final String? categoryId;

  /// The marker that says which app made the entry (plan 5.3).
  static const String source = 'sure_companion';

  String toJsonBody() => jsonEncode({
    'transaction': {
      'account_id': accountId,
      'date': date,
      'amount': amountText,
      'currency': currency,
      'nature': income ? 'income' : 'expense',
      'name': name,
      'category_id': ?categoryId,
      'external_id': externalId,
      'source': source,
    },
  });
}

/// A transaction as Sure returned it. Only what the app compares or keeps.
class ApiTransaction {
  const ApiTransaction({
    required this.id,
    required this.date,
    required this.amountCents,
    required this.income,
    required this.currency,
    required this.name,
    required this.accountId,
    this.categoryId,
    this.merchantId,
    this.tagIds = const [],
    required this.alreadyExisted,
  });

  final String id;
  final String date;

  /// Always positive (`amount_cents` in Sure is the absolute value).
  final int amountCents;
  final bool income;
  final String currency;
  final String name;
  final String accountId;
  final String? categoryId;
  final String? merchantId;
  final List<String> tagIds;

  /// HTTP 200: Sure already had this `external_id` and returned that
  /// transaction instead of creating a new one.
  final bool alreadyExisted;

  /// The version of the transaction the app last saw on the server. Stored as
  /// `base_snapshot` (plan 5.2); M5 compares it before every edit or delete.
  Map<String, Object?> toSnapshot() => {
    'date': date,
    'amount_cents': amountCents,
    'type': income ? 'income' : 'expense',
    'currency': currency,
    'name': name,
    'account_id': accountId,
    'category_id': categoryId,
    'merchant_id': merchantId,
    'tag_ids': tagIds,
  };

  /// Returns null if [json] is not a transaction the way Sure v0.7.6 sends it.
  static ApiTransaction? fromJson(
    Object? json, {
    required bool alreadyExisted,
  }) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final date = json['date'];
    final cents = json['amount_cents'];
    final classification = json['classification'];
    final currency = json['currency'];
    final name = json['name'];
    final account = json['account'];
    if (id is! String || id.isEmpty) return null;
    if (date is! String || date.length < 10) return null;
    if (cents is! int || cents < 0) return null;
    if (classification != 'income' && classification != 'expense') return null;
    if (currency is! String || currency.isEmpty) return null;
    if (name is! String) return null;
    if (account is! Map<String, dynamic>) return null;
    final accountId = account['id'];
    if (accountId is! String || accountId.isEmpty) return null;

    String? idOf(Object? nested) {
      if (nested is! Map<String, dynamic>) return null;
      final value = nested['id'];
      return value is String && value.isNotEmpty ? value : null;
    }

    final tags = json['tags'];
    return ApiTransaction(
      id: id,
      date: date.substring(0, 10),
      amountCents: cents,
      income: classification == 'income',
      currency: currency,
      name: name,
      accountId: accountId,
      categoryId: idOf(json['category']),
      merchantId: idOf(json['merchant']),
      tagIds: [
        if (tags is List)
          for (final t in tags)
            if (idOf(t) != null) idOf(t)!,
      ],
      alreadyExisted: alreadyExisted,
    );
  }
}
