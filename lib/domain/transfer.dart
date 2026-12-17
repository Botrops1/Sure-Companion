import 'entry.dart';

/// What the entry form hands over to save a transfer between two accounts (M7,
/// plan 1 question 1). Already checked by the caller: an amount above zero, two
/// different accounts of the same currency.
///
/// The phone makes TWO entries from it (the halves): an expense on [fromAccountId]
/// and an income on [toAccountId], same amount and date. Sure matches such a pair
/// as a transfer by itself, and the user confirms the match once in the web app.
class TransferDraft {
  const TransferDraft({
    required this.fromAccountId,
    required this.toAccountId,
    required this.currency,
    required this.amountCents,
    required this.date,
    required this.outName,
    required this.inName,
    this.typedNote,
  });

  final String fromAccountId;
  final String toAccountId;

  /// The currency of both accounts.
  final String currency;
  final int amountCents;

  /// `yyyy-MM-dd`.
  final String date;

  /// Sure's description of each half (plan 5.3), see [transferHalfNames].
  final String outName;
  final String inName;

  /// What the user typed in the note field, or null when it was left empty. Only
  /// a typed note is remembered for the suggestions.
  final String? typedNote;
}

/// The description of the two halves. Sure requires one. The user's note goes
/// to both; without a note they are named like Sure names the halves of a
/// transfer it makes itself ("Transfer to X" / "Transfer from Y").
({String out, String into}) transferHalfNames({
  required String note,
  required String fromName,
  required String toName,
}) {
  final text = note.trim();
  if (text.isNotEmpty) return (out: text, into: text);
  return (out: 'Transfer to $toName', into: 'Transfer from $fromName');
}

/// A transfer as the screens see it: its two halves (one of them may be missing
/// on the phone, for example after one half was deleted in the web app).
class Transfer {
  const Transfer(this.groupId, {this.out, this.into});

  final String groupId;

  /// The half on the account the money leaves.
  final Entry? out;

  /// The half on the account the money arrives in.
  final Entry? into;

  Iterable<Entry> get halves => [?out, ?into];

  /// Both halves are on the phone.
  bool get complete => out != null && into != null;

  Entry get first => (out ?? into)!;

  int get amountCents => first.amountCents;
  String get currency => first.currency;
  String get date => first.date;

  /// Something about a half still has to go to the server.
  bool get isWaiting => halves.any((h) => h.isWaiting);
  bool get needsAttention => halves.any((h) => h.needsAttention);

  /// The transfer can be changed as a whole: both halves are there and each may
  /// be changed (plan 6.5, last row). A transfer with one half left can only be
  /// deleted.
  bool get canEdit => complete && halves.every((h) => h.canEdit);

  /// Not on the server in its final form: used for "N waiting" counts.
  bool get notSynced => halves.any((h) => h.syncState != SyncState.synced);

  /// When the oldest half that the server does not have was saved or changed.
  DateTime get unsyncedSince {
    DateTime? oldest;
    for (final h in halves) {
      if (h.syncState == SyncState.synced) continue;
      final since = h.unsyncedSince ?? h.createdAt;
      if (oldest == null || since.isBefore(oldest)) oldest = since;
    }
    return oldest ?? first.createdAt;
  }

  /// The half the status line talks about: one with a problem, else one that
  /// waits, else the first.
  Entry get focus =>
      halves.where((h) => h.needsAttention).firstOrNull ??
      halves.where((h) => h.isWaiting).firstOrNull ??
      first;

  /// The note the user typed, or null when the halves carry the default names
  /// ([transferHalfNames]). A typed note is the name of BOTH halves; the
  /// default names differ ("Transfer to B" / "Transfer from A"). So with both
  /// halves on the phone the answer does not depend on the accounts' names, which
  /// the server may have changed since.
  ///
  /// [name] is another description to look at instead of the halves' own (the
  /// one the server holds for one half): then it is the default if it matches
  /// [fromName] / [toName] now.
  String? typedNote({
    required String? fromName,
    required String? toName,
    String? name,
  }) {
    if (name == null && out != null && into != null) {
      return out!.name == into!.name ? out!.name : null;
    }
    final text = name ?? first.name;
    final names = [?fromName, ?toName];
    return isDefaultTransferName(text, names) ? null : text;
  }
}

/// [name] is the description the app gives a half of a transfer made without a
/// note ("Transfer to X" / "Transfer from X"), for one of [accountNames].
bool isDefaultTransferName(String name, Iterable<String> accountNames) {
  for (final account in accountNames) {
    if (name == 'Transfer to $account' || name == 'Transfer from $account') {
      return true;
    }
  }
  return false;
}

/// One line of a list: an ordinary entry, or a whole transfer.
class ListItem {
  const ListItem.entry(Entry this.entry) : transfer = null;
  const ListItem.transfer(Transfer this.transfer) : entry = null;

  final Entry? entry;
  final Transfer? transfer;

  String get date => (entry ?? transfer!.first).date;

  /// The local ids a swipe-away of this line hides.
  Iterable<String> get localIds =>
      entry != null ? [entry!.localId] : transfer!.halves.map((h) => h.localId);
}

/// The total of the lines of one day, per currency, in the order the
/// currencies first appear (issue #101, like the day totals in Sure's web
/// app). Income counts plus, expenses minus. Transfers are left out: their two
/// halves always have the same currency and cancel out.
Map<String, int> dayTotals(Iterable<ListItem> items) {
  final totals = <String, int>{};
  for (final item in items) {
    final entry = item.entry;
    if (entry == null) continue;
    totals[entry.currency] = (totals[entry.currency] ?? 0) + entry.signedCents;
  }
  return totals;
}

/// Puts the two halves of each transfer into one line, at the place of the
/// first half in [entries]. Order is kept. A half whose partner is not in
/// [entries] is shown as a transfer with one half, unless [halvesOf] (all the
/// halves the phone has, by group id) knows the partner: for example a half that
/// is already synced next to one that still waits.
List<ListItem> groupTransfers(
  List<Entry> entries, {
  Map<String, List<Entry>> halvesOf = const {},
}) {
  final byGroup = <String, List<Entry>>{};
  for (final e in entries) {
    final group = e.transferGroupId;
    if (group == null || !e.type.isTransfer) continue;
    final list = byGroup.putIfAbsent(group, () => [...?halvesOf[group]]);
    if (!list.any((x) => x.localId == e.localId)) list.add(e);
  }
  final done = <String>{};
  final items = <ListItem>[];
  for (final e in entries) {
    final group = e.transferGroupId;
    if (group == null || !e.type.isTransfer) {
      items.add(ListItem.entry(e));
      continue;
    }
    if (!done.add(group)) continue;
    items.add(ListItem.transfer(transferOf(group, byGroup[group]!)));
  }
  return items;
}

/// The [Transfer] made of the entries of one group (at most one half of each
/// kind is used).
Transfer transferOf(String groupId, Iterable<Entry> halves) => Transfer(
  groupId,
  out: halves.where((h) => h.type == EntryType.transferOut).firstOrNull,
  into: halves.where((h) => h.type == EntryType.transferIn).firstOrNull,
);
