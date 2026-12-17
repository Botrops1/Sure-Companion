import 'entry.dart';
import 'note_suggestions.dart';

/// What an earlier entry offers to a draft made from a notification (issue
/// #95): its category, note and tags. Each part is null or empty when the
/// earlier entry has nothing usable for it.
class SimilarEntryProposal {
  const SimilarEntryProposal({
    required this.date,
    this.categoryId,
    this.note,
    this.tagIds = const [],
  });

  /// The earlier entry's date (`yyyy-MM-dd`), shown so the user knows which
  /// entry the proposal comes from.
  final String date;
  final String? categoryId;
  final String? note;
  final List<String> tagIds;

  bool get isEmpty => categoryId == null && note == null && tagIds.isEmpty;
}

/// The newest entry on the phone that looks like the draft, as a proposal, or
/// null.
///
/// - Only expenses or incomes of the same [type] (never a transfer half), and
///   never an entry that is about to be deleted.
/// - With a merchant ([merchantId], or a [newMerchantName] not on the server
///   yet): an entry with the same merchant (a new name matches ignoring case).
/// - Without a merchant: an entry with the same amount ([amountCents] and
///   [currency]). With neither, nothing.
/// - The newest by date (then by when it was made on the phone) that offers
///   anything wins. It offers its category when it is not split and
///   [knownCategory] still lists it, its name when that is a note the user wrote
///   (not the merchant's or the category's name, see [isRememberableNote]), and
///   its tags that [knownTag] still lists.
SimilarEntryProposal? similarEntryProposal(
  Iterable<Entry> entries, {
  required EntryType type,
  String? merchantId,
  String? newMerchantName,
  int? amountCents,
  String? currency,
  required bool Function(String id) knownCategory,
  required bool Function(String id) knownTag,
  String? Function(String id)? categoryName,
  String? Function(Entry entry)? merchantName,
}) {
  if (type.isTransfer) return null;
  final typed = newMerchantName?.trim().toLowerCase();
  final byMerchant = merchantId != null || (typed != null && typed.isNotEmpty);
  if (!byMerchant && (amountCents == null || currency == null)) return null;

  bool fits(Entry e) {
    if (e.type != type || e.isTransferHalf) return false;
    if (e.syncState == SyncState.pendingDelete) return false;
    if (byMerchant) {
      if (merchantId != null && e.merchantId == merchantId) return true;
      final other = e.newMerchantName?.trim().toLowerCase();
      return merchantId == null && other != null && other == typed;
    }
    return e.amountCents == amountCents && e.currency == currency;
  }

  final seen = <String>{};
  final found = [
    for (final e in entries)
      if (seen.add(e.localId) && fits(e)) e,
  ];
  found.sort((a, b) {
    final byDate = b.date.compareTo(a.date);
    if (byDate != 0) return byDate;
    return b.createdAt.compareTo(a.createdAt);
  });

  for (final e in found) {
    final category = e.splitLines == null ? e.categoryId : null;
    final keptCategory = category != null && knownCategory(category)
        ? category
        : null;
    final note =
        isRememberableNote(
          e.name,
          categoryName: e.categoryId == null
              ? null
              : categoryName?.call(e.categoryId!),
          merchantName: merchantName?.call(e),
        )
        ? e.name.trim()
        : null;
    final proposal = SimilarEntryProposal(
      date: e.date,
      categoryId: keptCategory,
      note: note,
      tagIds: [
        for (final t in e.tagIds)
          if (knownTag(t)) t,
      ],
    );
    if (!proposal.isEmpty) return proposal;
  }
  return null;
}
