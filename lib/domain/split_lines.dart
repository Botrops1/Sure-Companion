import 'dart:convert';

import 'money.dart';

/// One part of a split entry: a category and its share of the total, in minor
/// units (never a double). Plan 14, "Split entries".
class SplitLine {
  const SplitLine({
    required this.categoryId,
    required this.cents,
    this.serverId,
  });

  final String categoryId;

  /// Always above zero; the entry's type gives the direction.
  final int cents;

  /// The id Sure gave this part once the split reached the server, else null.
  /// Used to recognise the part when the transactions are downloaded, so the
  /// history does not show it next to the entry it belongs to.
  final String? serverId;

  SplitLine withServerId(String? id) =>
      SplitLine(categoryId: categoryId, cents: cents, serverId: id);

  Map<String, Object?> toJson() => {
    'category_id': categoryId,
    'amount_cents': cents,
    if (serverId != null) 'server_id': serverId,
  };

  @override
  bool operator ==(Object other) =>
      other is SplitLine &&
      other.categoryId == categoryId &&
      other.cents == cents &&
      other.serverId == serverId;

  @override
  int get hashCode => Object.hash(categoryId, cents, serverId);
}

/// Reading, writing and checking the lines of a split entry. Pure: no database,
/// no screen.
abstract final class SplitLines {
  /// The fewest parts a split has. One part is no split.
  static const int minLines = 2;

  /// A sensible upper limit for a phone form (Sure has none that we know of).
  static const int maxLines = 20;

  static String encode(List<SplitLine> lines) =>
      jsonEncode([for (final l in lines) l.toJson()]);

  /// The lines stored in the database, or null for no split. Anything that is
  /// not a list of valid lines (two or more) counts as "no split" instead of
  /// throwing: a damaged value must never stop the history from opening.
  static List<SplitLine>? decode(String? text) {
    if (text == null || text.isEmpty) return null;
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! List) return null;
    final lines = <SplitLine>[];
    for (final item in json) {
      if (item is! Map<String, dynamic>) return null;
      final category = item['category_id'];
      final cents = item['amount_cents'];
      final serverId = item['server_id'];
      if (category is! String || category.isEmpty) return null;
      if (cents is! int || cents <= 0) return null;
      lines.add(
        SplitLine(
          categoryId: category,
          cents: cents,
          serverId: serverId is String && serverId.isNotEmpty ? serverId : null,
        ),
      );
    }
    return lines.length >= minLines ? lines : null;
  }

  static int sum(Iterable<SplitLine> lines) =>
      lines.fold(0, (total, l) => total + l.cents);

  /// The lines add up to [totalCents] exactly, and there are enough of them.
  static bool addsUp(List<SplitLine> lines, int totalCents) =>
      lines.length >= minLines && sum(lines) == totalCents;

  /// The same parts (category and amount), in any order, ignoring server ids.
  /// This is how a split that is already on the server is recognised as the one
  /// the phone wanted to make.
  static bool sameParts(List<SplitLine> a, List<SplitLine> b) {
    if (a.length != b.length) return false;
    String key(SplitLine l) => '${l.categoryId}|${l.cents}';
    final x = [for (final l in a) key(l)]..sort();
    final y = [for (final l in b) key(l)]..sort();
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  /// The amount a part has in Sure's request: Sure uses the parent's own sign
  /// convention, where money going out is positive and money coming in is
  /// negative (verified in Sure v0.7.6, `Api::V1::SplitsController`).
  static String sureAmount(
    SplitLine line,
    String currency, {
    required bool income,
  }) {
    final text = Money(line.cents, currency).toDecimalString();
    return income ? '-$text' : text;
  }
}

/// What the form shows about the amounts of its split rows. [amounts] has one
/// entry per row: the cents typed there, or null when the row is empty or the
/// text is not a valid amount.
class SplitBalance {
  const SplitBalance({required this.totalCents, required this.amounts});

  /// The entry's amount from the main amount field, or null when it is empty or
  /// not valid yet.
  final int? totalCents;
  final List<int?> amounts;

  /// Every row has a valid amount.
  bool get complete => amounts.every((a) => a != null);

  int get typedSum => amounts.fold(0, (s, a) => s + (a ?? 0));

  /// The total minus what the rows hold (negative: the rows hold too much).
  /// Null while the total is not known.
  int? get left => totalCents == null ? null : totalCents! - typedSum;

  /// The amount the LAST row gets by itself (decision: the owner's request,
  /// "after the second to last amount, the last one is filled in"): only when
  /// the total is known, every other row has an amount, and something is left.
  int? get autoLast {
    final total = totalCents;
    if (total == null || amounts.length < minAutoRows) return null;
    var others = 0;
    for (var i = 0; i < amounts.length - 1; i++) {
      final a = amounts[i];
      if (a == null) return null;
      others += a;
    }
    final rest = total - others;
    return rest > 0 ? rest : null;
  }

  static const int minAutoRows = 2;

  /// The rows add up to the total.
  bool get addsUp => complete && totalCents != null && left == 0;
}
