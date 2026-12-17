/// Creating, reading, changing and deleting transactions (Sure v0.7.6:
/// `Api::V1::TransactionsController`, view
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
    this.merchantId,
    this.tagIds = const [],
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
  final String? merchantId;

  /// Always sent (an empty list means "no tags").
  final List<String> tagIds;

  /// The marker that says which app made the entry (plan 5.3).
  static const String source = ApiTransaction.sourceName;

  String toJsonBody() => jsonEncode({
    'transaction': {
      'account_id': accountId,
      'date': date,
      'amount': amountText,
      'currency': currency,
      'nature': income ? 'income' : 'expense',
      'name': name,
      'category_id': ?categoryId,
      'merchant_id': ?merchantId,
      'tag_ids': tagIds,
      'external_id': externalId,
      'source': source,
    },
  });
}

/// Everything the app sends to change one synced transaction
/// (`PATCH /transactions/:id`, plan 2 point 1 and the table in plan 1).
///
/// What is NOT sent, on purpose: `account_id` (Sure cannot change it, moving is
/// delete + create) and `notes` (plan 5.3). `tag_ids` is always sent in full
/// (Sure replaces the tags only when it is sent, and `[]` clears them);
/// `merchant_id` only when there is one (Sure ignores a blank one, so a merchant
/// cannot be removed through the API).
class UpdateTransactionRequest {
  const UpdateTransactionRequest({
    required this.date,
    required this.amountText,
    required this.currency,
    required this.income,
    required this.name,
    this.categoryId,
    this.merchantId,
    this.tagIds = const [],
  });

  /// `yyyy-MM-dd`.
  final String date;

  /// Positive decimal text such as `12.50`, see [NewTransactionRequest].
  final String amountText;

  /// The account's own currency (always sent, plan 1).
  final String currency;

  /// Sent as `nature` (always, plan 1): this is how expense <-> income works.
  final bool income;
  final String name;

  /// Sure ignores a blank category, so a transaction cannot lose its category
  /// through the API; the app always has one for expenses and income.
  final String? categoryId;
  final String? merchantId;

  /// Always sent in full: Sure replaces the tags only when this is present.
  final List<String> tagIds;

  String toJsonBody() => jsonEncode({
    'transaction': {
      'date': date,
      'amount': amountText,
      'currency': currency,
      'nature': income ? 'income' : 'expense',
      'name': name,
      'category_id': ?categoryId,
      'merchant_id': ?merchantId,
      'tag_ids': tagIds,
    },
  });
}

/// Everything the app sends to split one synced transaction into parts
/// (`POST` or `PATCH /transactions/:id/split`, Sure v0.7.6
/// `Api::V1::SplitsController`).
///
/// The parts must add up to the parent's amount exactly, and use the parent's
/// own sign: money going out is positive, money coming in is negative. Sure
/// gives each part the parent's date, account and currency, and (when no
/// merchant is sent) the parent's merchant; it does NOT give them the parent's
/// tags, so the tags are sent with every part.
class SplitRequest {
  const SplitRequest({required this.parts, this.tagIds = const []});

  /// One entry per part: the amount as decimal text in Sure's sign convention
  /// (see [SplitLines.sureAmount]) and the category id.
  final List<({String amountText, String categoryId})> parts;

  /// The entry's tags, repeated on every part.
  final List<String> tagIds;

  String toJsonBody() => jsonEncode({
    'split': {
      'splits': [
        for (final p in parts)
          {
            'amount': p.amountText,
            'category_id': p.categoryId,
            'tag_ids': tagIds,
          },
      ],
    },
  });
}

/// What Sure answers about a split (`GET`, `POST` and `PATCH .../split`): the
/// parts it holds, as transactions.
class ApiSplit {
  const ApiSplit(this.parts);

  final List<ApiTransaction> parts;

  /// Null if [json] is not a split the way Sure v0.7.6 sends it (a `children`
  /// list of transactions).
  static ApiSplit? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final children = json['children'];
    if (children is! List || children.isEmpty) return null;
    final parts = <ApiTransaction>[];
    for (final child in children) {
      final part = ApiTransaction.fromJson(child, alreadyExisted: true);
      if (part == null) return null;
      parts.add(part);
    }
    return ApiSplit(parts);
  }
}

/// What `GET /transactions` returned for the whole requested period.
class TransactionsDownload {
  const TransactionsDownload(
    this.items, {
    this.unreadable = 0,
    this.truncated = false,
  });

  final List<ApiTransaction> items;

  /// The server has more pages than the app is willing to read. The list is
  /// only the first part, so nothing may be concluded from a transaction being
  /// *missing* from it.
  final bool truncated;

  /// How many entries of the answer were not in a shape the app understands
  /// and were left out. While this is not zero the list is not complete, so
  /// nothing may be concluded from a transaction being *missing* from it.
  final int unreadable;

  /// Everything was read and understood: a transaction that is not in the list
  /// is not on the server (in the asked period and accounts).
  bool get complete => unreadable == 0 && !truncated;
}

/// One page of `GET /transactions`.
class TransactionsPage {
  const TransactionsPage(this.items, this.unreadable, this.totalPages);

  final List<ApiTransaction> items;
  final int unreadable;
  final int totalPages;

  static TransactionsPage? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final list = json['transactions'];
    if (list is! List) return null;
    final items = <ApiTransaction>[];
    var unreadable = 0;
    for (final element in list) {
      final parsed = ApiTransaction.fromJson(element, alreadyExisted: false);
      if (parsed == null) {
        unreadable++;
      } else {
        items.add(parsed);
      }
    }
    final pagination = json['pagination'];
    final totalPages = pagination is Map<String, dynamic>
        ? pagination['total_pages']
        : null;
    return TransactionsPage(
      items,
      unreadable,
      totalPages is int && totalPages >= 1 ? totalPages : 1,
    );
  }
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
    this.externalId,
    this.source,
    this.readOnlyReason,
    this.kind,
    this.excluded = false,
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

  /// The `source` of every transaction this app creates (plan 5.3).
  static const String sourceName = 'sure_companion';

  /// What the phone sent when it created the transaction (the entry's local id,
  /// or the fresh id after a move). Empty for transactions made in the web app.
  final String? externalId;
  final String? source;

  /// Why the phone must not change this transaction (`split`, `web_transfer`),
  /// or null. See [readOnlyReasonOf].
  final String? readOnlyReason;

  /// Sure's `kind` (`standard`, `funds_movement`, `cc_payment`, `loan_payment`,
  /// `one_time`, `investment_contribution`), or null when the answer has none.
  /// Says how Sure's budgets and reports count the transaction (issue #106).
  final String? kind;

  /// Sure's `excluded`: left out of Sure's budgets and reports (also the
  /// original of a split).
  final bool excluded;

  /// The version of the transaction the app last saw on the server. Stored as
  /// `base_snapshot` (plan 5.2); it is compared before every edit or delete
  /// (plan 7, `lib/domain/server_version.dart`).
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
    final kind = json['kind'];
    final externalId = json['external_id'];
    final source = json['source'];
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
      externalId: externalId is String && externalId.isNotEmpty
          ? externalId
          : null,
      source: source is String && source.isNotEmpty ? source : null,
      readOnlyReason: readOnlyReasonOf(json),
      kind: kind is String && kind.isNotEmpty ? kind : null,
      excluded: json['excluded'] == true,
    );
  }

  /// Splits and transfers made in the web app are shown but never changed
  /// (plan 2 point 1, decision Q15). Sure marks a split parent with
  /// `split_parent`; a transfer has a `transfer` object, and its kind is one of
  /// the transfer kinds. Anything that is not clearly one of these stays
  /// editable.
  static String? readOnlyReasonOf(Map<String, dynamic> json) {
    if (json['split_parent'] == true ||
        json['parent_entry_id'] is String ||
        json['split_parent_id'] is String) {
      return 'split';
    }
    const transferKinds = {'funds_movement', 'cc_payment', 'loan_payment'};
    if (json['transfer'] != null || transferKinds.contains(json['kind'])) {
      return 'web_transfer';
    }
    return null;
  }
}
