import 'money.dart';

/// What kind of entry (plan 5.2). Transfers arrive in M7.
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
    this.attemptedAccountId,
    this.baseSnapshot,
    this.unsyncedSince,
    this.attemptCount = 0,
    this.lastAttemptAt,
    this.lastError,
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

  Money get money => Money(amountCents, currency);
  bool get isIncome => type == EntryType.income;

  /// Waiting to be created on the server (the only kind the queue sends in M4).
  bool get isWaiting => syncState == SyncState.pendingCreate;
  bool get needsAttention => syncState == SyncState.needsAttention;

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

  /// HTTP 403 whose Sure code is not `insufficient_scope`.
  static const String forbidden = 'forbidden';

  /// HTTP 403: the key may only read.
  static const String insufficientScope = 'insufficient_scope';

  /// Codes that mean "the key is the problem" for an entry that still waits. A
  /// list of what counts, so a code added later is never blamed on the key by
  /// accident.
  static bool isKeyProblem(String code) =>
      code == unauthorized ||
      code == keyProblem ||
      code == forbidden ||
      code == insufficientScope;
}

/// What the entry form hands over to be saved. Already checked by the caller
/// (amount above zero, an account and a category chosen).
class EntryDraft {
  const EntryDraft({
    required this.type,
    required this.accountId,
    required this.currency,
    required this.amountCents,
    required this.date,
    required this.categoryId,
    required this.name,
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
