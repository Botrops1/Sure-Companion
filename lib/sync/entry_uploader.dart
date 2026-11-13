import 'dart:async';

import '../api/api_result.dart';
import '../api/api_transaction.dart';
import '../api/sure_api_client.dart';
import '../data/repo/entries_repository.dart';
import '../domain/entry.dart';
import '../security/safe_logger.dart';
import 'accounts_sync.dart';
import 'connection_service.dart';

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

  /// The server answered, but with something that is not Sure's answer (for
  /// example a redirect). Nothing was created.
  failed,
}

class UploadOutcome {
  const UploadOutcome(this.status, {this.code});

  final UploadStatus status;

  /// A short code such as `validation_failed` (the entry's `last_error`).
  final String? code;
}

/// Sends a saved entry to Sure (plan 6.2 step 4, `pending_create`). One entry,
/// one request. M3 sends right after saving; the waiting queue with retries
/// and backoff is M4.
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
    this._accounts, {
    SafeLogger? logger,
    this.balanceRefreshDelay = const Duration(seconds: 10),
  }) : _log = logger ?? SafeLogger.instance;

  final SureApiClient _client;
  final EntriesRepository _entries;
  final AccountsSync _accounts;
  final SafeLogger _log;

  /// Sure recalculates balances a moment after a change, in a background job.
  /// The accounts are read again this long after an upload (plan 6.2 step 6).
  final Duration balanceRefreshDelay;

  Timer? _refreshTimer;

  Future<UploadOutcome> upload(String localId, ServerSession session) async {
    final entry = await _entries.byId(localId);
    if (entry == null ||
        entry.syncState != SyncState.pendingCreate ||
        entry.attempt == SendAttempt.inFlight ||
        !(entry.type == EntryType.expense || entry.type == EntryType.income)) {
      return const UploadOutcome(UploadStatus.skipped);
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
        externalId: entry.localId,
        date: entry.date,
        amountText: entry.money.toDecimalString(),
        currency: entry.currency,
        income: entry.isIncome,
        name: entry.name,
        categoryId: entry.categoryId,
      ),
    );

    switch (result) {
      case ApiOk(:final value):
        return _stored(entry, accountId, value, session);
      case ApiErr(:final failure):
        return _failed(localId, failure);
    }
  }

  Future<UploadOutcome> _stored(
    Entry entry,
    String accountId,
    ApiTransaction server,
    ServerSession session,
  ) async {
    // The server has it. Does it look the way the phone saved it? A 200 means
    // Sure already had this external_id. If the numbers differ (for example the
    // currency has another number of decimals on the server), the user decides:
    // the phone never claims "sent" for something that is not what was typed.
    final same =
        server.amountCents == entry.amountCents &&
        server.income == entry.isIncome &&
        server.date == entry.date &&
        server.accountId == accountId &&
        server.currency == entry.currency &&
        server.categoryId == entry.categoryId &&
        server.name == entry.name;
    _scheduleBalanceRefresh(session);
    if (same) {
      await _entries.markSynced(entry.localId, server);
      _log.log(LogEvent.entrySent, count: 1);
      return const UploadOutcome(UploadStatus.sent);
    }
    await _entries.markNeedsAttention(
      entry.localId,
      'differs_from_server',
      server: server,
    );
    _log.log(LogEvent.entryNeedsAttention, count: 1);
    return const UploadOutcome(
      UploadStatus.differs,
      code: 'differs_from_server',
    );
  }

  Future<UploadOutcome> _failed(String localId, ApiFailure failure) async {
    switch (failure.kind) {
      case ApiFailureKind.unauthorized:
        await _entries.markNotSent(localId, 'unauthorized');
        _log.log(LogEvent.entryNotSent, count: 1);
        return const UploadOutcome(
          UploadStatus.unauthorized,
          code: 'unauthorized',
        );
      case ApiFailureKind.forbidden:
        final code = failure.errorCode ?? 'forbidden';
        await _entries.markNotSent(localId, code);
        _log.log(LogEvent.entryNotSent, count: 1);
        return UploadOutcome(UploadStatus.forbidden, code: code);
      case ApiFailureKind.rateLimited:
        await _entries.markNotSent(localId, 'rate_limited');
        _log.log(LogEvent.entryNotSent, count: 1);
        return const UploadOutcome(
          UploadStatus.rateLimited,
          code: 'rate_limited',
        );
      case ApiFailureKind.redirected:
        await _entries.markNotSent(localId, 'redirected');
        _log.log(LogEvent.entryNotSent, count: 1);
        return const UploadOutcome(UploadStatus.failed, code: 'redirected');
      case ApiFailureKind.rejected:
        final code = failure.errorCode ?? 'rejected';
        await _entries.markNeedsAttention(localId, code);
        _log.log(LogEvent.entryNeedsAttention, count: 1);
        return UploadOutcome(UploadStatus.rejected, code: code);
      case ApiFailureKind.network:
      case ApiFailureKind.timeout:
      case ApiFailureKind.serverError:
      case ApiFailureKind.unexpected:
        final code = switch (failure.kind) {
          ApiFailureKind.network => 'network',
          ApiFailureKind.timeout => 'timeout',
          ApiFailureKind.serverError => 'server_error',
          _ => 'unexpected',
        };
        await _entries.markUnknown(localId, code);
        _log.log(LogEvent.entryUnknown, count: 1);
        return UploadOutcome(UploadStatus.uncertain, code: code);
    }
  }

  /// One extra read of the accounts a few seconds after an upload, so the
  /// balance on the phone catches up. Several uploads within the delay share
  /// one read.
  void _scheduleBalanceRefresh(ServerSession session) {
    if (_refreshTimer?.isActive ?? false) return;
    _refreshTimer = Timer(balanceRefreshDelay, () async {
      try {
        await _accounts.refreshAccounts(session.choice, session.apiKey);
      } catch (e) {
        // Only the type, never the message (it could hold data).
        _log.log(LogEvent.uiError, error: e);
      }
    });
  }

  void dispose() => _refreshTimer?.cancel();
}
