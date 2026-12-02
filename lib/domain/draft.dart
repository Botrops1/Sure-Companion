import 'dart:convert';

import 'entry.dart';

/// Where a draft came from.
enum DraftOrigin {
  /// "Save as draft" in the entry form.
  form('form'),

  /// A payment notification of a watched app (decision Q25).
  notification('notification');

  const DraftOrigin(this.dbName);
  final String dbName;

  static DraftOrigin fromDb(String text) => values.firstWhere(
    (o) => o.dbName == text,
    orElse: () => DraftOrigin.form,
  );
}

/// An unfinished entry that stays on this phone (plan "Drafts and payment
/// notifications"). Never sent to the server. Only [date] and [type] are always
/// there; everything else is filled in when the user finishes it.
class Draft {
  const Draft({
    required this.id,
    required this.content,
    required this.origin,
    required this.createdAt,
    this.sourceApp,
    this.sourceText,
  });

  final String id;
  final DraftContent content;
  final DraftOrigin origin;

  /// The package of the app whose notification made it. Never logged.
  final String? sourceApp;

  /// The notification's title and text. For display only. Never logged, never
  /// sent.
  final String? sourceText;
  final DateTime createdAt;

  bool get fromNotification => origin == DraftOrigin.notification;
}

/// What a draft holds: the fields of the entry form, all optional but the date.
class DraftContent {
  const DraftContent({
    required this.type,
    required this.date,
    this.accountId,
    this.toAccountId,
    this.amountCents,
    this.currency,
    this.categoryId,
    this.merchantId,
    this.newMerchantName,
    this.note,
    this.tagIds = const [],
    this.accountSplit,
    this.categorySplit,
  }) : assert(
         (amountCents == null) == (currency == null),
         'an amount always comes with its currency',
       );

  /// `expense`, `income` or `transferOut`.
  final EntryType type;

  /// `yyyy-MM-dd`.
  final String date;
  final String? accountId;

  /// Transfer drafts only.
  final String? toAccountId;

  /// In minor units of [currency]; never a double.
  final int? amountCents;
  final String? currency;
  final String? categoryId;
  final String? merchantId;
  final String? newMerchantName;
  final String? note;
  final List<String> tagIds;

  /// Issue #69: the entry is split between accounts and not finished yet. Two
  /// or more parts (the part's [DraftSplitPart.id] is an account id); the
  /// first part's account is [accountId], and [amountCents] is the total. Null
  /// for no split. Never for a transfer.
  final List<DraftSplitPart>? accountSplit;

  /// The same for a split between categories (the part's id is a category id;
  /// the first part's category is [categoryId]).
  final List<DraftSplitPart>? categorySplit;
}

/// One row of a draft split (by account or by category): either half may still
/// be missing.
class DraftSplitPart {
  const DraftSplitPart({this.id, this.amountCents, this.currency})
    : assert(
        (amountCents == null) == (currency == null),
        'an amount always comes with its currency',
      );

  /// The account or category of the row, or null while none is chosen.
  final String? id;

  /// In minor units of [currency]; never a double.
  final int? amountCents;
  final String? currency;

  @override
  bool operator ==(Object other) =>
      other is DraftSplitPart &&
      other.id == id &&
      other.amountCents == amountCents &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(id, amountCents, currency);

  /// The JSON kept in `drafts.account_split` ([key] `account_id`) or
  /// `drafts.category_split` ([key] `category_id`).
  static String encode(List<DraftSplitPart> parts, String key) => jsonEncode([
    for (final p in parts)
      {
        key: p.id,
        if (p.amountCents != null) 'amount_cents': p.amountCents,
        if (p.currency != null) 'currency': p.currency,
      },
  ]);

  /// The parts kept in the database, or null for no split. Anything damaged is
  /// "no split" instead of an error: a draft must always open.
  static List<DraftSplitPart>? decode(String? text, String key) {
    if (text == null || text.isEmpty) return null;
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! List) return null;
    final parts = <DraftSplitPart>[];
    for (final item in json) {
      if (item is! Map<String, dynamic>) return null;
      final id = item[key];
      final cents = item['amount_cents'];
      final currency = item['currency'];
      final hasAmount = cents is int && currency is String && cents > 0;
      parts.add(
        DraftSplitPart(
          id: id is String && id.isNotEmpty ? id : null,
          amountCents: hasAmount ? cents : null,
          currency: hasAmount ? currency : null,
        ),
      );
    }
    return parts.length >= 2 ? parts : null;
  }
}

/// The longest notification text a draft keeps (plan: at most 1000
/// characters).
const int maxDraftSourceTextLength = 1000;

/// [text] cut to [maxDraftSourceTextLength] characters.
String clipSourceText(String text) => text.length > maxDraftSourceTextLength
    ? text.substring(0, maxDraftSourceTextLength)
    : text;
