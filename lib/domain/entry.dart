import 'money.dart';
import 'server_version.dart';
import 'split_lines.dart';

/// What kind of entry (plan 5.2). A transfer is two entries, one per half
/// (M7): [transferOut] on the account the money leaves, [transferIn] on the
/// account it arrives in. They share a `transfer_group_id`.
enum EntryType {
  expense('expense'),
  income('income'),
  transferOut('transfer_out'),
  transferIn('transfer_in');

  const EntryType(this.dbName);

  /// The text stored in the database.
  final String dbName;

  static EntryType fromDb(String text) =>
      values.firstWhere((t) => t.dbName == text);

  /// Money comes in (income, the receiving half of a transfer). The ONE place
  /// that says which direction an entry has.
  bool get isCredit => this == income || this == transferIn;

  /// One of the two halves of a transfer.
  bool get isTransfer => this == transferOut || this == transferIn;
}

/// Where an entry stands against the server (plan 5.2).
enum SyncState {
  synced('synced'),
  pendingCreate('pending_create'),
  pendingUpdate('pending_update'),
  pendingDelete('pending_delete'),
  needsAttention('needs_attention');

  const SyncState(this.dbName);
  final String dbName;

  static SyncState fromDb(String text) =>
      values.firstWhere((s) => s.dbName == text);
}

/// Did a request for this entry leave the phone, and do we know what became of
/// it? (plan 6.4)
enum SendAttempt {
  /// Nothing was sent, or the server clearly refused it (so nothing was
  /// created).
  none('none'),

  /// A request is on its way. If the app is stopped now, this stays and is
  /// treated like [unknown] (M4).
  inFlight('in_flight'),

  /// A request was sent but we do not know if it arrived (timeout, lost
  /// connection, server error).
  unknown('unknown');

  const SendAttempt(this.dbName);
  final String dbName;

  static SendAttempt fromDb(String text) =>
      values.firstWhere((a) => a.dbName == text);
}

/// An entry as the screens and the sync see it. Built by `EntriesRepository`.
class Entry {
  const Entry({
    required this.localId,
    required this.type,
    required this.accountId,
    required this.amountCents,
    required this.currency,
    required this.date,
    required this.name,
    required this.syncState,
    required this.attempt,
    required this.createdAt,
    this.serverId,
    this.categoryId,
    this.merchantId,
    this.newMerchantName,
    this.tagIds = const [],
    this.attemptedAccountId,
    this.baseSnapshot,
    this.unsyncedSince,
    this.attemptCount = 0,
    this.lastAttemptAt,
    this.lastError,
    this.externalId,
    this.origin = 'phone',
    this.readOnlyReason,
    this.transferGroupId,
    this.splitLines,
    this.splitSent = false,
    this.kind,
    this.excluded = false,
  });

  final String localId;
  final String? serverId;
  final EntryType type;
  final String accountId;

  /// Always positive; [type] gives the direction.
  final int amountCents;
  final String currency;

  /// `yyyy-MM-dd`.
  final String date;
  final String? categoryId;

  /// The merchant on the server, or null.
  final String? merchantId;

  /// A merchant the user typed that the server does not have yet. The sync
  /// creates it before it sends the entry (plan 6.2 step 4). Never logged.
  final String? newMerchantName;

  /// Ids of the tags (plan 5.2).
  final List<String> tagIds;

  /// The description Sure shows (the user's note). Never logged.
  final String name;
  final SyncState syncState;
  final SendAttempt attempt;
  final String? attemptedAccountId;
  final String? baseSnapshot;
  final DateTime? unsyncedSince;

  /// How many times in a row the server answered a send of this entry with an
  /// error (HTTP 5xx), each within a day of the one before. Three in a row stop
  /// the automatic sending (plan 6.3). Any other result in between (for example
  /// no connection) starts the count again, and network failures are never
  /// counted: being offline is no reason to give up.
  final int attemptCount;

  /// When the last send of this entry started.
  final DateTime? lastAttemptAt;

  /// A short code, never a message with content.
  final String? lastError;
  final DateTime createdAt;

  /// The `external_id` the next create carries, when it is not [localId]
  /// (after a move to another account, plan 6.4 rule 3).
  final String? externalId;

  /// `phone` or `server` (downloaded).
  final String origin;

  /// `split`, `web_transfer` or null (plan 6.5): why the phone only shows this
  /// entry.
  final String? readOnlyReason;

  /// Links the two halves of a transfer made on the phone (plan 5.2), else null.
  final String? transferGroupId;

  /// The parts of an entry split on the phone (two or more, adding up to
  /// [amountCents]), else null. [categoryId] is the first part's category.
  final List<SplitLine>? splitLines;

  /// The server holds the split ([splitLines] then carry the parts' ids).
  final bool splitSent;

  /// Sure's `kind` as last downloaded (`standard`, `funds_movement`, ...), or
  /// null when the server has not described the entry yet (issue #106).
  final String? kind;

  /// Sure leaves the entry out of its budgets and reports (issue #106).
  final bool excluded;

  /// Every category the entry counts in: its parts' categories when it is
  /// split, else its one category (or none).
  List<String> get categoryIds => splitLines != null
      ? [for (final l in splitLines!) l.categoryId]
      : [?categoryId];

  /// The phone made a split that the server does not have yet. The entry is
  /// not `synced` until it does (the sync sends the split after the entry).
  bool get hasPendingSplit => splitLines != null && !splitSent;

  Money get money => Money(amountCents, currency);
  bool get isIncome => type == EntryType.income;

  /// Money comes in: income, or the receiving half of a transfer. This (not
  /// [isIncome]) is what Sure's `nature` follows.
  bool get isCredit => type.isCredit;

  /// One half of a transfer (plan 6.5, last row).
  bool get isTransferHalf => type.isTransfer && transferGroupId != null;

  /// What creates of this entry carry as `external_id`.
  String get sendId => externalId ?? localId;

  /// Something about this entry still has to go to the server: a create, a
  /// change or a delete.
  bool get isWaiting =>
      syncState == SyncState.pendingCreate ||
      syncState == SyncState.pendingUpdate ||
      syncState == SyncState.pendingDelete;
  bool get needsAttention => syncState == SyncState.needsAttention;

  /// The phone only shows this entry (plan 6.5, decision Q15).
  bool get isReadOnly => readOnlyReason != null;

  /// The user may change this entry. Not a split or a transfer from the web
  /// app, and not an entry whose delete is already on its way.
  bool get canEdit =>
      !isReadOnly &&
      syncState != SyncState.pendingDelete &&
      !(needsAttention && EntryError.isDeleteStop(lastError));

  /// The version of this entry the server had when the phone last looked.
  ServerVersion? get serverVersion => ServerVersion.fromJsonText(baseSnapshot);

  /// Does the server's [version] hold exactly what this entry holds? An entry
  /// whose merchant is not created yet cannot match (the merchant is written to
  /// it first).
  bool matches(ServerVersion version) =>
      newMerchantName == null &&
      version.merchantId == merchantId &&
      sameTags(version.tagIds, tagIds) &&
      version.amountCents == amountCents &&
      version.income == isCredit &&
      version.date == date &&
      version.accountId == accountId &&
      version.currency == currency &&
      version.categoryId == categoryId &&
      version.name == name;

  /// The same tags, whatever their order.
  static bool sameTags(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final x = [...a]..sort();
    final y = [...b]..sort();
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  /// The amount with its sign: expenses count against the balance.
  int get signedCents => type.isCredit ? amountCents : -amountCents;
}

/// The short codes kept in an entry's `last_error`. Never a message, never
/// content (CLAUDE.md "Logging and privacy"). Sure's own 422 and 403 codes
/// (for example `validation_failed`, `insufficient_scope`) are kept as they
/// come; the codes below are the app's own.
abstract final class EntryError {
  /// No address answered, so nothing was sent.
  static const String offline = 'offline';

  /// A request was sent, but no answer came (lost connection).
  static const String network = 'network';
  static const String timeout = 'timeout';

  /// HTTP 5xx. Often: the account is not shared with full control (plan 1 Q4).
  static const String serverError = 'server_error';

  /// The server answered with something that is not Sure's answer.
  static const String unexpected = 'unexpected';
  static const String serverProblem = 'server_problem';
  static const String redirected = 'redirected';

  /// No key, or a key that does not work (HTTP 401).
  static const String unauthorized = 'unauthorized';
  static const String keyProblem = 'key_problem';
  static const String rateLimited = 'rate_limited';
  static const String wrongFamily = 'wrong_family';

  /// The server has the entry, but not the way it was typed.
  static const String differsFromServer = 'differs_from_server';

  /// The account or category of a waiting entry is gone on the server (plan
  /// 6.2 step 3, decision Q6). The entry is not sent.
  static const String accountGone = 'account_gone';
  static const String categoryGone = 'category_gone';

  /// A tag or the merchant of a waiting entry is gone on the server (plan 6.2
  /// step 3). The entry is not sent.
  static const String tagGone = 'tag_gone';
  static const String merchantGone = 'merchant_gone';

  /// The new merchant of an entry could not be created yet (the server did not
  /// answer as expected). The entry waits; nothing about the transaction was
  /// sent.
  static const String merchantUnavailable = 'merchant_unavailable';

  /// Sure refused to create the new merchant (HTTP 422).
  static const String merchantRejected = 'merchant_rejected';

  /// A new tag of the entry could not be created yet (the server did not answer
  /// as expected). The entry waits; nothing about the transaction was sent.
  static const String tagUnavailable = 'tag_unavailable';

  /// Sure refused to create a new tag of the entry and does not have one of that
  /// name either (HTTP 422).
  static const String tagRejected = 'tag_rejected';

  /// HTTP 403 whose Sure code is not `insufficient_scope`.
  static const String forbidden = 'forbidden';

  /// HTTP 403: the key may only read.
  static const String insufficientScope = 'insufficient_scope';

  /// The third server error in a row while changing or deleting an entry that
  /// the server has. Like [serverError] for a create, but it remembers what
  /// "try again" has to do (plan 6.3).
  static const String serverErrorUpdate = 'server_error_update';
  static const String serverErrorDelete = 'server_error_delete';

  /// Sure refused to split the entry (HTTP 422 and no split of this entry on
  /// the server): it is pending, excluded or a transfer there. Nothing was
  /// split. The user opens the entry and takes the split away, or splits it in
  /// the web app.
  static const String splitRefused = 'split_refused';

  /// The server already holds a split of this transaction, but with other
  /// parts than the phone has (it was split in the web app meanwhile).
  static const String splitDiffers = 'split_differs';

  /// Sure refused a delete (HTTP 422), or the re-send of the create that comes
  /// before a delete of an unclear entry. The entry stays, and "try again"
  /// resumes the DELETE.
  static const String deleteRejected = 'delete_rejected';

  /// The entry is in trouble while the user wanted it deleted. It is not
  /// shown in the history and cannot be edited: "try again" is all there is.
  static bool isDeleteStop(String? code) =>
      code == serverErrorDelete || code == deleteRejected;

  /// Any of the "stopped after three server errors" codes.
  static bool isServerErrorStop(String? code) =>
      code == serverError ||
      code == serverErrorUpdate ||
      code == serverErrorDelete;

  /// Reasons that need a decision on a screen of their own (plan 13, screen 9)
  /// instead of "try again".
  static bool needsResolving(String? code) =>
      code == conflict ||
      code == goneOnServer ||
      code == deleteConflict ||
      code == differsFromServer ||
      code == accountGone ||
      code == categoryGone ||
      code == tagGone ||
      code == merchantGone ||
      code == merchantRejected ||
      code == tagRejected;

  /// The entry was changed in the web app after the phone last saw it, and the
  /// phone has a change of its own too (plan 7). Nothing was sent.
  static const String conflict = 'conflict';

  /// The entry is gone on the server (deleted in the web app) and the phone
  /// has a change for it (plan 6.3, HTTP 404 on update).
  static const String goneOnServer = 'gone_on_server';

  /// The phone wants to delete the entry, but it was changed in the web app
  /// after the phone last saw it (plan 6.2 step 4).
  static const String deleteConflict = 'delete_conflict';

  /// Codes that mean "the key is the problem" for an entry that still waits. A
  /// list of what counts, so a code added later is never blamed on the key by
  /// accident.
  static bool isKeyProblem(String code) =>
      code == unauthorized ||
      code == keyProblem ||
      code == forbidden ||
      code == insufficientScope;
}

/// The reasons an entry is shown but not changed (`read_only_reason`).
abstract final class EntryReadOnly {
  static const String split = 'split';
  static const String webTransfer = 'web_transfer';

  /// An entry of a month before the current one, loaded with "Load older"
  /// (issue #19). Made on the phone only, never sent by the server.
  static const String older = 'older';
}

/// What the entry form hands over to be saved, as a new entry or as the new
/// content of an existing one. Already checked by the caller (amount above
/// zero, an account and a category chosen).
class EntryDraft {
  const EntryDraft({
    required this.type,
    required this.accountId,
    required this.currency,
    required this.amountCents,
    required this.date,
    required this.categoryId,
    required this.name,
    this.merchantId,
    this.newMerchantName,
    this.tagIds = const [],
    this.typedNote,
    this.splits,
  });

  final EntryType type;
  final String accountId;

  /// The account's own currency (plan: always send it).
  final String currency;
  final int amountCents;

  /// `yyyy-MM-dd`, see [isoDate].
  final String date;
  final String categoryId;

  /// Already resolved with [resolveEntryName].
  final String name;

  /// A merchant the server has. At most one of this and [newMerchantName].
  final String? merchantId;

  /// A merchant the user typed that the server does not have yet.
  final String? newMerchantName;
  final List<String> tagIds;

  /// What the user typed in the note field, or null when it was left empty (the
  /// name is then the merchant's or the category's). Only a typed note is
  /// remembered for the suggestions (plan 5.4).
  final String? typedNote;

  /// The parts of a split entry (two or more, adding up to [amountCents]), or
  /// null. [categoryId] is then the first part's category.
  final List<SplitLine>? splits;
}

/// Sure requires a name for every transaction (plan 5.3). It is the user's note;
/// if that is empty, the merchant name (from M6) and then the category name.
String? resolveEntryName({
  required String note,
  String? merchantName,
  String? categoryName,
}) {
  for (final candidate in [note, merchantName, categoryName]) {
    final text = candidate?.trim();
    if (text != null && text.isNotEmpty) return text;
  }
  return null;
}

/// A calendar date as `yyyy-MM-dd`, from the year, month and day only (the
/// time of day and the time zone are ignored on purpose).
String isoDate(DateTime day) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${day.year.toString().padLeft(4, '0')}-${two(day.month)}-${two(day.day)}';
}
