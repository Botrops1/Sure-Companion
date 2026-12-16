import 'dart:async';

import '../api/api_result.dart';
import '../api/api_transaction.dart';
import '../api/sure_api_client.dart';
import '../data/repo/entries_repository.dart';
import '../domain/entry.dart';
import '../security/safe_logger.dart';
import 'accounts_sync.dart';
import 'connection_service.dart';
import 'merchant_creator.dart';
import 'tag_creator.dart';

/// What happened to one entry when it was sent.
enum UploadStatus {
  /// The server has the entry now (state `synced`).
  sent,

  /// Nothing was done: the entry is not waiting to be created, or another send
  /// of it is running.
  skipped,

  /// HTTP 401: the key no longer works. Nothing was created.
  unauthorized,

  /// HTTP 403: the key may not write. Nothing was created.
  forbidden,

  /// HTTP 429: the server asked us to wait. Nothing was created.
  rateLimited,

  /// HTTP 422: Sure rejected the data. The entry is `needs_attention`.
  rejected,

  /// The server has the entry, but not the way the phone has it. The entry is
  /// `needs_attention`.
  differs,

  /// The request may or may not have arrived (no answer, server error). The
  /// entry stays `pending_create` with `attempt = unknown`.
  uncertain,

  /// The third server error (HTTP 5xx) in a row: the entry is
  /// `needs_attention` and is not sent again by itself (plan 6.3). The request
  /// may have arrived, so the account stays locked.
  gaveUp,

  /// The server answered, but with something that is not Sure's answer (for
  /// example a redirect). Nothing was created.
  failed,

  /// A change or a delete was NOT sent because the user has to decide first:
  /// the entry was changed or deleted in the web app (plan 7), or the server
  /// refused the change. The entry is `needs_attention`.
  needsDecision,
}

class UploadOutcome {
  const UploadOutcome(this.status, {this.code, this.retryAfter});

  final UploadStatus status;

  /// From HTTP 429: how long the server asked us to wait.
  final Duration? retryAfter;

  /// A short code such as `validation_failed` (the entry's `last_error`).
  final String? code;
}

/// Creates one saved entry on Sure (plan 6.2 step 4, `pending_create`): one
/// entry, one request. Changes and deletes of entries the server already has
/// are `EntryChangeUploader`'s job. The queue (`QueueSync`) decides which
/// entries are sent, in which order and when to stop.
///
/// Rules it keeps (plan 6.4):
/// - the request carries `external_id` = the entry's local id, so repeating it
///   can never create a second transaction,
/// - the entry is marked "in flight" in the database before the request leaves,
/// - nothing is ever deleted: every problem is written to the entry.
class EntryUploader {
  EntryUploader(
    this._client,
    this._entries,
    this._accounts,
    this._merchants,
    this._tags, {
    SafeLogger? logger,
    DateTime Function()? clock,
    this.balanceRefreshDelay = const Duration(seconds: 10),
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  /// Three server errors in a row stop the automatic sending of an entry.
  static const int maxServerErrors = 3;

  /// Server errors are counted "per day" (plan 6.3): if the last try was longer
  /// ago than this, the count starts again.
  static const Duration serverErrorWindow = Duration(hours: 24);

  final SureApiClient _client;
  final EntriesRepository _entries;
  final AccountsSync _accounts;

  /// Makes a merchant the user typed before its transaction is sent.
  final MerchantCreator _merchants;

  /// Makes the tags the user created on the phone (issue #61).
  final TagCreator _tags;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// Sure recalculates balances a moment after a change, in a background job.
  /// The accounts are read again this long after an upload (plan 6.2 step 6).
  final Duration balanceRefreshDelay;

  Timer? _refreshTimer;

  /// Sends the create of [localId].
  ///
  /// [forDelete] is the first half of deleting an entry whose send was unclear
  /// (plan 6.4 rule 4): the create is sent again, so that the server's answer
  /// tells its id, and the delete follows with that id. The entry stays
  /// `pending_delete` throughout.
  Future<UploadOutcome> upload(
    String localId,
    ServerSession session, {
    bool forDelete = false,
  }) async {
    final first = await _entries.byId(localId);
    final expected = forDelete
        ? SyncState.pendingDelete
        : SyncState.pendingCreate;
    if (first == null ||
        first.syncState != expected ||
        (forDelete && first.serverId != null) ||
        first.attempt == SendAttempt.inFlight) {
      return const UploadOutcome(UploadStatus.skipped);
    }

    // What the entry was before this request. A clear refusal of this request
    // must not make an earlier unclear send look harmless.
    final before = first.attempt == SendAttempt.unknown
        ? SendAttempt.unknown
        : SendAttempt.none;

    // A merchant the user typed is made first (plan 6.2 step 4). No request for
    // the transaction has left yet, so a failure here leaves nothing unclear.
    // (Not when the entry is only being sent to be deleted.)
    var entry = first;
    if (!forDelete && entry.tagIds.isNotEmpty) {
      final stop = await _tags.ensure(entry, session, before: before);
      if (stop != null) return stop;
      final fresh = await _entries.byId(localId);
      if (fresh == null || fresh.syncState != expected) {
        return const UploadOutcome(UploadStatus.skipped);
      }
      entry = fresh;
    }
    if (!forDelete && entry.newMerchantName != null) {
      final stop = await _merchants.ensure(entry, session, before: before);
      if (stop != null) return stop;
      final fresh = await _entries.byId(localId);
      if (fresh == null || fresh.syncState != expected) {
        return const UploadOutcome(UploadStatus.skipped);
      }
      entry = fresh;
    }

    // Plan 6.4 rule 3: while an earlier send is unresolved, the entry goes to
    // the account it was sent to before, even if the entry was changed since.
    final accountId = entry.attempt == SendAttempt.unknown
        ? (entry.attemptedAccountId ?? entry.accountId)
        : entry.accountId;
    await _entries.markInFlight(localId, accountId);

    final result = await _client.createTransaction(
      session.choice.address,
      session.apiKey,
      NewTransactionRequest(
        accountId: accountId,
        externalId: entry.sendId,
        date: entry.date,
        amountText: entry.money.toDecimalString(),
        currency: entry.currency,
        income: entry.isCredit,
        name: entry.name,
        categoryId: entry.categoryId,
        merchantId: entry.merchantId,
        tagIds: entry.tagIds,
      ),
    );

    switch (result) {
      case ApiOk(:final value):
        return _stored(entry, accountId, value, session);
      case ApiErr(:final failure):
        return _failed(entry, before, failure, forDelete);
    }
  }

  /// The server has the entry. [EntriesRepository.settleCreated] decides what
  /// the row becomes, looking at the row as it is now (an edit or a delete made
  /// while the request was on its way is kept).
  Future<UploadOutcome> _stored(
    Entry entry,
    String accountId,
    ApiTransaction server,
    ServerSession session,
  ) async {
    _scheduleBalanceRefresh(session);
    final settled = await _entries.settleCreated(entry, accountId, server);
    switch (settled) {
      case Settled.synced:
      case Settled.changeFollows:
      case Settled.deleting:
        // The server has it (a change or a delete may go up next).
        _log.log(LogEvent.entrySent, count: 1);
        return const UploadOutcome(UploadStatus.sent);
      case Settled.differs:
        // The server has the entry, but not the way the phone has it (for
        // example another number of decimals, or an edit in the web app after
        // an unclear first send): the user decides.
        _log.log(LogEvent.entryNeedsAttention, count: 1);
        return const UploadOutcome(
          UploadStatus.differs,
          code: EntryError.differsFromServer,
        );
      case Settled.gone:
        return const UploadOutcome(UploadStatus.skipped);
    }
  }

  Future<UploadOutcome> _failed(
    Entry entry,
    SendAttempt before,
    ApiFailure failure,
    bool forDelete,
  ) async {
    final localId = entry.localId;
    switch (failure.kind) {
      case ApiFailureKind.unauthorized:
        await _entries.markNotSent(
          localId,
          EntryError.unauthorized,
          attempt: before,
        );
        _log.log(LogEvent.entryNotSent, count: 1);
        return const UploadOutcome(
          UploadStatus.unauthorized,
          code: EntryError.unauthorized,
        );
      case ApiFailureKind.forbidden:
        // Sure's own code for a read-only key; anything else is just "forbidden".
        final code = failure.errorCode == EntryError.insufficientScope
            ? EntryError.insufficientScope
            : EntryError.forbidden;
        await _entries.markNotSent(localId, code, attempt: before);
        _log.log(LogEvent.entryNotSent, count: 1);
        return UploadOutcome(UploadStatus.forbidden, code: code);
      case ApiFailureKind.rateLimited:
        await _entries.markNotSent(
          localId,
          EntryError.rateLimited,
          attempt: before,
        );
        _log.log(LogEvent.entryNotSent, count: 1);
        return UploadOutcome(
          UploadStatus.rateLimited,
          code: EntryError.rateLimited,
          retryAfter: failure.retryAfter,
        );
      case ApiFailureKind.redirected:
        await _entries.markNotSent(
          localId,
          EntryError.redirected,
          attempt: before,
        );
        _log.log(LogEvent.entryNotSent, count: 1);
        return const UploadOutcome(
          UploadStatus.failed,
          code: EntryError.redirected,
        );
      case ApiFailureKind.rejected:
        // The user's wish to delete is kept: "try again" resumes the delete.
        final code = forDelete
            ? EntryError.deleteRejected
            : (failure.errorCode ?? 'rejected');
        // Sure refused this request, so nothing was created by it. An earlier
        // unclear send stays unclear (plan 6.4 rule 3).
        await _entries.markNeedsAttention(localId, code, attempt: before);
        _log.log(LogEvent.entryNeedsAttention, count: 1);
        return UploadOutcome(UploadStatus.rejected, code: code);
      case ApiFailureKind.serverError:
        return _serverError(entry, EntryError.serverError, forDelete);
      case ApiFailureKind.unexpected:
      case ApiFailureKind.notFound:
        // Not an answer Sure gives to a create: treated like an unreadable one.
        return _serverError(entry, EntryError.unexpected, forDelete);
      case ApiFailureKind.network:
      case ApiFailureKind.timeout:
        // Being offline is no reason to give up: not counted (plan 6.3).
        final code = failure.kind == ApiFailureKind.network
            ? EntryError.network
            : EntryError.timeout;
        await _entries.markUnknown(localId, code);
        _log.log(LogEvent.entryUnknown, count: 1);
        return UploadOutcome(UploadStatus.uncertain, code: code);
    }
  }

  /// HTTP 5xx or an unreadable answer: the request may have arrived. Counted;
  /// the third one in a row (each within a day of the one before) stops the
  /// automatic sending and asks the user (plan 6.3). Any other result in
  /// between starts the count again.
  Future<UploadOutcome> _serverError(
    Entry entry,
    String code,
    bool forDelete,
  ) async {
    final last = entry.lastAttemptAt;
    final inARow =
        last != null &&
        _clock().difference(last) < serverErrorWindow &&
        (entry.lastError == EntryError.serverError ||
            entry.lastError == EntryError.unexpected);
    final count = (inARow ? entry.attemptCount : 0) + 1;
    await _entries.markUnknown(entry.localId, code, serverErrors: count);
    if (count >= maxServerErrors) {
      // Keep the unclear state: it may exist on the server.
      final stopCode = forDelete
          ? EntryError.serverErrorDelete
          : EntryError.serverError;
      await _entries.markNeedsAttention(
        entry.localId,
        stopCode,
        keepAttempt: true,
      );
      _log.log(LogEvent.entryNeedsAttention, count: 1);
      return UploadOutcome(UploadStatus.gaveUp, code: stopCode);
    }
    _log.log(LogEvent.entryUnknown, count: 1);
    return UploadOutcome(UploadStatus.uncertain, code: code);
  }

  /// One extra read of the accounts a few seconds after an upload, so the
  /// balance on the phone catches up. Several uploads within the delay share
  /// one read.
  void scheduleBalanceRefresh(ServerSession session) =>
      _scheduleBalanceRefresh(session);

  void _scheduleBalanceRefresh(ServerSession session) {
    if (_refreshTimer?.isActive ?? false) return;
    _refreshTimer = Timer(balanceRefreshDelay, () async {
      try {
        await _accounts.refreshAccounts(session.choice, session.apiKey);
      } catch (e, s) {
        // Only the type, never the message (it could hold data).
        _log.log(LogEvent.uiError, error: e, stack: s);
      }
    });
  }

  void dispose() => _refreshTimer?.cancel();
}
