import 'entry.dart';

/// A shortcut (plan 5.4, 13 screen 11, M8): a shop button that prefills the
/// entry form. Only [label] and [type] are always there; what else the shortcut
/// holds is prefilled and the rest of the form stays as usual.
class Shortcut {
  const Shortcut({
    required this.id,
    required this.label,
    required this.position,
    required this.type,
    this.accountId,
    this.categoryId,
    this.merchantId,
    this.newMerchantName,
    this.note,
    this.tagIds = const [],
  });

  final String id;

  /// The button's text. For display only. Never logged.
  final String label;
  final int position;

  /// `expense` or `income`.
  final EntryType type;
  final String? accountId;
  final String? categoryId;
  final String? merchantId;

  /// A merchant the server does not have yet (the sync makes it, plan 6.2 step
  /// 4). At most one of this and [merchantId].
  final String? newMerchantName;
  final String? note;
  final List<String> tagIds;

  /// The shortcut as the editor hands it over, with the id and place it has.
  ShortcutDraft toDraft() => ShortcutDraft(
    label: label,
    type: type,
    accountId: accountId,
    categoryId: categoryId,
    merchantId: merchantId,
    newMerchantName: newMerchantName,
    note: note,
    tagIds: tagIds,
  );
}

/// What the editor hands over to be saved, as a new shortcut or as the new
/// content of an existing one. Already checked by the caller ([label] cleaned
/// with [cleanShortcutLabel]).
class ShortcutDraft {
  const ShortcutDraft({
    required this.label,
    required this.type,
    this.accountId,
    this.categoryId,
    this.merchantId,
    this.newMerchantName,
    this.note,
    this.tagIds = const [],
  });

  final String label;
  final EntryType type;
  final String? accountId;
  final String? categoryId;
  final String? merchantId;
  final String? newMerchantName;
  final String? note;
  final List<String> tagIds;
}

/// The longest label: it has to fit on a chip.
const int maxShortcutLabelLength = 30;

/// A label as typed, made fit for a chip: whitespace collapsed to single spaces
/// and at most [maxShortcutLabelLength] characters. Null if nothing is left.
String? cleanShortcutLabel(String typed) {
  final text = typed.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.isEmpty) return null;
  return text.length > maxShortcutLabelLength
      ? text.substring(0, maxShortcutLabelLength).trim()
      : text;
}

/// What the phone knows about the server's data right now, as four questions.
/// Each says whether the shortcut may still use that id: the phone lists it, the
/// server still lists it and (for an account) the home screen shows it, because
/// the entry form only offers those accounts.
class ShortcutLookups {
  const ShortcutLookups({
    required this.accountUsable,
    required this.categoryUsable,
    required this.merchantUsable,
    required this.tagUsable,
  });

  final bool Function(String id) accountUsable;
  final bool Function(String id) categoryUsable;
  final bool Function(String id) merchantUsable;
  final bool Function(String id) tagUsable;
}

/// Which parts of a shortcut point at something that is not there any more
/// (deleted on the server, or an account that is no longer shown). Plan 14, M8:
/// the shortcut shows a warning and asks for a replacement; nothing is dropped
/// by itself.
class ShortcutProblems {
  const ShortcutProblems({
    this.account = false,
    this.category = false,
    this.merchant = false,
    this.tagIds = const [],
  });

  static const ShortcutProblems none = ShortcutProblems();

  final bool account;
  final bool category;
  final bool merchant;

  /// The tags that are gone.
  final List<String> tagIds;

  bool get any => account || category || merchant || tagIds.isNotEmpty;
}

/// Checks [shortcut] against what the phone knows. An id the phone does not
/// know at all counts as gone (the same rule as for waiting entries, plan 6.2
/// step 3).
ShortcutProblems checkShortcut(Shortcut shortcut, ShortcutLookups lookups) {
  final account = shortcut.accountId;
  final category = shortcut.categoryId;
  final merchant = shortcut.merchantId;
  return ShortcutProblems(
    account: account != null && !lookups.accountUsable(account),
    category: category != null && !lookups.categoryUsable(category),
    merchant: merchant != null && !lookups.merchantUsable(merchant),
    tagIds: [
      for (final id in shortcut.tagIds)
        if (!lookups.tagUsable(id)) id,
    ],
  );
}

/// What the entry form starts with when a shortcut is tapped. Everything is
/// already checked: nothing in it points at something that is gone.
class ShortcutPrefill {
  const ShortcutPrefill({
    required this.type,
    this.accountId,
    this.categoryId,
    this.merchantId,
    this.newMerchantName,
    this.note,
    this.tagIds = const [],
  });

  final EntryType type;
  final String? accountId;
  final String? categoryId;
  final String? merchantId;
  final String? newMerchantName;
  final String? note;
  final List<String> tagIds;
}

/// The prefill of [shortcut] without the parts in [problems] ("use anyway"
/// leaves them empty for the user to fill in). [existingMerchantId] answers
/// whether the server has a merchant of that name by now: a typed merchant that
/// exists is used by its id, so it is never created a second time.
ShortcutPrefill prefillOf(
  Shortcut shortcut,
  ShortcutProblems problems, {
  String? Function(String name)? existingMerchantId,
}) {
  var merchantId = problems.merchant ? null : shortcut.merchantId;
  var newMerchantName = shortcut.newMerchantName;
  if (merchantId == null && newMerchantName != null) {
    final found = existingMerchantId?.call(newMerchantName);
    if (found != null) {
      merchantId = found;
      newMerchantName = null;
    }
  }
  return ShortcutPrefill(
    type: shortcut.type,
    accountId: problems.account ? null : shortcut.accountId,
    categoryId: problems.category ? null : shortcut.categoryId,
    merchantId: merchantId,
    newMerchantName: newMerchantName,
    note: shortcut.note,
    tagIds: [
      for (final id in shortcut.tagIds)
        if (!problems.tagIds.contains(id)) id,
    ],
  );
}
