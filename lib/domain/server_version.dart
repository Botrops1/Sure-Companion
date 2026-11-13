import 'dart:convert';

/// The version of a transaction as the server holds it: exactly the fields the
/// app cares about when it asks "did anybody change this in the web app?"
/// (plan 7: amount, date, account, name, category, merchant, tags, plus the
/// direction and the currency).
///
/// It is what the app stores as `base_snapshot` (the version it last saw) and
/// what it builds from a fresh `GET /transactions/:id`. Sure's own `updated_at`
/// cannot be used for this: edits of amount, date and name do not change it
/// (plan 1, "Other verified details").
class ServerVersion {
  const ServerVersion({
    required this.date,
    required this.amountCents,
    required this.income,
    required this.currency,
    required this.name,
    required this.accountId,
    this.categoryId,
    this.merchantId,
    this.tagIds = const [],
  });

  /// `yyyy-MM-dd`.
  final String date;

  /// Always positive.
  final int amountCents;
  final bool income;
  final String currency;
  final String name;
  final String accountId;
  final String? categoryId;
  final String? merchantId;
  final List<String> tagIds;

  /// From the map that `ApiTransaction.toSnapshot()` makes (or its stored JSON).
  /// Null if it is not that shape.
  static ServerVersion? fromMap(Object? map) {
    if (map is! Map) return null;
    final date = map['date'];
    final cents = map['amount_cents'];
    final type = map['type'];
    final currency = map['currency'];
    final name = map['name'];
    final account = map['account_id'];
    if (date is! String ||
        cents is! int ||
        (type != 'income' && type != 'expense') ||
        currency is! String ||
        name is! String ||
        account is! String) {
      return null;
    }
    final category = map['category_id'];
    final merchant = map['merchant_id'];
    final tags = map['tag_ids'];
    return ServerVersion(
      date: date,
      amountCents: cents,
      income: type == 'income',
      currency: currency,
      name: name,
      accountId: account,
      categoryId: category is String ? category : null,
      merchantId: merchant is String ? merchant : null,
      tagIds: [
        if (tags is List)
          for (final t in tags)
            if (t is String) t,
      ],
    );
  }

  /// From the JSON text stored in the database. Null for no text or text that
  /// is not a snapshot.
  static ServerVersion? fromJsonText(String? text) {
    if (text == null) return null;
    try {
      return fromMap(jsonDecode(text));
    } on FormatException {
      return null;
    }
  }

  /// Same fields, in the shape that is stored as `base_snapshot`.
  Map<String, Object?> toMap() => {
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

  /// True when nobody changed anything the app cares about. The order of the
  /// tags does not matter.
  bool sameAs(ServerVersion other) {
    if (date != other.date ||
        amountCents != other.amountCents ||
        income != other.income ||
        currency != other.currency ||
        name != other.name ||
        accountId != other.accountId ||
        categoryId != other.categoryId ||
        merchantId != other.merchantId) {
      return false;
    }
    final mine = [...tagIds]..sort();
    final theirs = [...other.tagIds]..sort();
    if (mine.length != theirs.length) return false;
    for (var i = 0; i < mine.length; i++) {
      if (mine[i] != theirs[i]) return false;
    }
    return true;
  }
}
