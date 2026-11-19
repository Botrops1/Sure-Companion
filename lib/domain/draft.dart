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
}

/// The longest notification text a draft keeps (plan: at most 1000
/// characters).
const int maxDraftSourceTextLength = 1000;

/// [text] cut to [maxDraftSourceTextLength] characters.
String clipSourceText(String text) => text.length > maxDraftSourceTextLength
    ? text.substring(0, maxDraftSourceTextLength)
    : text;
