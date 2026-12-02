import 'date_period.dart';
import 'entry.dart';
import 'transfer.dart';

/// Filters and sorting of the transaction history (issue #50, decision Q26).
///
/// Everything here works on the entries the phone already holds (plan 3.1:
/// screens read only the local database), so it is plain Dart without any
/// server or Flutter code and can be tested alone.

/// What kind of line it is.
enum HistoryKind { expense, income, transfer }

/// The ready-made choices for the period (plus a range of the user's own).
enum DatePreset {
  /// Everything the history holds (the default).
  any,
  last7,
  last30,

  /// The family's current "month" (see `currentPeriod`).
  thisPeriod,

  /// The family's "month" before it.
  lastPeriod,

  /// [HistoryFilter.customStart] and [HistoryFilter.customEnd]; either may be
  /// missing (then that side is open).
  custom,
}

/// How the history is ordered.
enum HistorySort { newest, oldest, largest, smallest }

/// The names the filter needs to search by text and to group categories. The
/// screens implement it with what they already know; tests with plain maps.
abstract interface class HistoryNames {
  String? accountName(String id);
  String? categoryLabel(String? id);

  /// The parent of a subcategory, so choosing "Food" also finds "Food › Cafe".
  String? categoryParentId(String? id);
  String? merchantName(String? id);
  String? tagName(String id);
}

const Object _keep = Object();

/// What the user chose to see. Empty sets and nulls mean "no restriction".
class HistoryFilter {
  const HistoryFilter({
    this.accountIds = const {},
    this.categoryIds = const {},
    this.merchantIds = const {},
    this.tagIds = const {},
    this.kind,
    this.dates = DatePreset.any,
    this.customStart,
    this.customEnd,
    this.text = '',
    this.minCents,
    this.maxCents,
  });

  static const none = HistoryFilter();

  final Set<String> accountIds;
  final Set<String> categoryIds;
  final Set<String> merchantIds;
  final Set<String> tagIds;
  final HistoryKind? kind;
  final DatePreset dates;

  /// `yyyy-MM-dd`, only for [DatePreset.custom].
  final String? customStart;
  final String? customEnd;

  /// Free text. Never logged.
  final String text;

  /// The amount's size (without sign), in cents. At least / at most; both
  /// included.
  final int? minCents;
  final int? maxCents;

  HistoryFilter copyWith({
    Set<String>? accountIds,
    Set<String>? categoryIds,
    Set<String>? merchantIds,
    Set<String>? tagIds,
    Object? kind = _keep,
    DatePreset? dates,
    Object? customStart = _keep,
    Object? customEnd = _keep,
    String? text,
    Object? minCents = _keep,
    Object? maxCents = _keep,
  }) => HistoryFilter(
    accountIds: accountIds ?? this.accountIds,
    categoryIds: categoryIds ?? this.categoryIds,
    merchantIds: merchantIds ?? this.merchantIds,
    tagIds: tagIds ?? this.tagIds,
    kind: identical(kind, _keep) ? this.kind : kind as HistoryKind?,
    dates: dates ?? this.dates,
    customStart: identical(customStart, _keep)
        ? this.customStart
        : customStart as String?,
    customEnd: identical(customEnd, _keep)
        ? this.customEnd
        : customEnd as String?,
    text: text ?? this.text,
    minCents: identical(minCents, _keep) ? this.minCents : minCents as int?,
    maxCents: identical(maxCents, _keep) ? this.maxCents : maxCents as int?,
  );

  bool get hasText => text.trim().isNotEmpty;
  bool get hasAmount => minCents != null || maxCents != null;
  bool get hasDates =>
      dates != DatePreset.any &&
      (dates != DatePreset.custom || customStart != null || customEnd != null);

  /// How many separate restrictions are on (the text box counts too).
  int get activeCount =>
      (accountIds.isEmpty ? 0 : 1) +
      (categoryIds.isEmpty ? 0 : 1) +
      (merchantIds.isEmpty ? 0 : 1) +
      (tagIds.isEmpty ? 0 : 1) +
      (kind == null ? 0 : 1) +
      (hasDates ? 1 : 0) +
      (hasAmount ? 1 : 0) +
      (hasText ? 1 : 0);

  bool get isActive => activeCount > 0;

  /// The dates to keep, or null for all. [today] is the phone's day and
  /// [current] the calendar month the history starts from (issue #88).
  DatePeriod? range(DateTime today, DatePeriod current) {
    switch (dates) {
      case DatePreset.any:
        return null;
      case DatePreset.last7:
        return DatePeriod(
          isoDate(DateTime(today.year, today.month, today.day - 6)),
          isoDate(today),
        );
      case DatePreset.last30:
        return DatePeriod(
          isoDate(DateTime(today.year, today.month, today.day - 29)),
          isoDate(today),
        );
      case DatePreset.thisPeriod:
        return current;
      case DatePreset.lastPeriod:
        return calendarMonthBefore(current.start);
      case DatePreset.custom:
        if (customStart == null && customEnd == null) return null;
        return DatePeriod(
          customStart ?? '0000-01-01',
          customEnd ?? '9999-12-31',
        );
    }
  }

  /// The lines of [items] that fit every restriction, in their order.
  List<ListItem> apply(
    List<ListItem> items,
    HistoryNames names, {
    required DateTime today,
    required DatePeriod current,
  }) {
    if (!isActive) return items;
    final dateRange = range(today, current);
    final words = [
      for (final w in text.toLowerCase().split(RegExp(r'\s+')))
        if (w.isNotEmpty) w,
    ];
    return [
      for (final item in items)
        if (_matches(item, names, dateRange, words)) item,
    ];
  }

  bool _matches(
    ListItem item,
    HistoryNames names,
    DatePeriod? dateRange,
    List<String> words,
  ) {
    final entry = item.entry;
    final transfer = item.transfer;
    final isTransfer = transfer != null || entry!.type.isTransfer;
    final kindOf = isTransfer
        ? HistoryKind.transfer
        : entry.isIncome
        ? HistoryKind.income
        : HistoryKind.expense;
    if (kind != null && kind != kindOf) return false;

    if (dateRange != null && !dateRange.contains(item.date)) return false;

    final cents = transfer?.amountCents ?? entry!.amountCents;
    if (minCents != null && cents < minCents!) return false;
    if (maxCents != null && cents > maxCents!) return false;

    final accounts = transfer != null
        ? transfer.halves.map((h) => h.accountId).toList()
        : [entry!.accountId];
    if (accountIds.isNotEmpty && !accounts.any(accountIds.contains)) {
      return false;
    }

    // A transfer has no category, merchant or tags: these restrictions leave
    // it out.
    final single = transfer == null ? entry : null;
    if (categoryIds.isNotEmpty) {
      // A split entry is found by any of its parts' categories.
      final own = single?.categoryIds ?? const <String>[];
      if (!own.any(
        (id) =>
            categoryIds.contains(id) ||
            categoryIds.contains(names.categoryParentId(id)),
      )) {
        return false;
      }
    }
    if (merchantIds.isNotEmpty &&
        !(single?.merchantId != null &&
            merchantIds.contains(single!.merchantId))) {
      return false;
    }
    if (tagIds.isNotEmpty && !(single?.tagIds.any(tagIds.contains) ?? false)) {
      return false;
    }

    if (words.isNotEmpty) {
      final haystack = _haystack(item, accounts, names);
      if (!words.every(haystack.contains)) return false;
    }
    return true;
  }

  /// All the words the line shows or carries, in lower case.
  static String _haystack(
    ListItem item,
    List<String> accounts,
    HistoryNames names,
  ) {
    final parts = <String?>[for (final a in accounts) names.accountName(a)];
    final transfer = item.transfer;
    if (transfer != null) {
      for (final h in transfer.halves) {
        parts.add(h.name);
      }
    } else {
      final e = item.entry!;
      parts
        ..add(e.name)
        ..addAll(e.categoryIds.map(names.categoryLabel))
        ..add(names.merchantName(e.merchantId))
        ..add(e.newMerchantName)
        ..addAll(e.tagIds.map(names.tagName));
    }
    return [
      for (final p in parts)
        if (p != null && p.isNotEmpty) p,
    ].join('\n').toLowerCase();
  }
}

/// [items] in the order the user chose. Entries that tie keep the order they
/// had (the list sort of Dart is not stable by itself).
List<ListItem> sortHistory(List<ListItem> items, HistorySort sort) {
  if (sort == HistorySort.newest) return items;
  int cents(ListItem i) => i.transfer?.amountCents ?? i.entry!.amountCents;
  final indexed = [
    for (var i = 0; i < items.length; i++) (index: i, item: items[i]),
  ];
  indexed.sort((a, b) {
    var byKey = switch (sort) {
      HistorySort.newest => 0,
      HistorySort.oldest => a.item.date.compareTo(b.item.date),
      HistorySort.largest => cents(b.item).compareTo(cents(a.item)),
      HistorySort.smallest => cents(a.item).compareTo(cents(b.item)),
    };
    // Same amount: the newer date first.
    if (byKey == 0 &&
        (sort == HistorySort.largest || sort == HistorySort.smallest)) {
      byKey = b.item.date.compareTo(a.item.date);
    }
    return byKey != 0 ? byKey : a.index.compareTo(b.index);
  });
  return [for (final x in indexed) x.item];
}

/// One entry of a list the user chooses from.
class HistoryChoice {
  const HistoryChoice(this.id, this.label);
  final String id;
  final String label;
}

/// What the filter lists offer: the categories, merchants and tags that the
/// lines of [items] use (a category's parent too), by name. Asking for a
/// merchant that no loaded entry has would only give an empty list.
({
  List<HistoryChoice> categories,
  List<HistoryChoice> merchants,
  List<HistoryChoice> tags,
})
historyChoices(Iterable<ListItem> items, HistoryNames names) {
  final categories = <String>{};
  final merchants = <String>{};
  final tags = <String>{};
  for (final item in items) {
    final e = item.entry;
    if (e == null) continue;
    for (final category in e.categoryIds) {
      categories.add(category);
      final parent = names.categoryParentId(category);
      if (parent != null) categories.add(parent);
    }
    if (e.merchantId != null) merchants.add(e.merchantId!);
    tags.addAll(e.tagIds);
  }
  List<HistoryChoice> sorted(Set<String> ids, String? Function(String) label) {
    final list = [
      for (final id in ids)
        if (label(id) case final text?) HistoryChoice(id, text),
    ];
    list.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    return list;
  }

  return (
    categories: sorted(categories, names.categoryLabel),
    merchants: sorted(merchants, names.merchantName),
    tags: sorted(tags, names.tagName),
  );
}
