import '../api/api_result.dart';
import '../api/api_transaction.dart';
import '../api/sure_api_client.dart';
import '../data/repo/entries_repository.dart';
import '../domain/entry.dart';
import '../domain/server_version.dart';
import '../domain/split_lines.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';
import 'entry_uploader.dart';
import 'merchant_creator.dart';
import 'tag_creator.dart';

/// Sends the changes and deletes of entries that the server already has (plan
/// 6.2 step 4, `pending_update` and `pending_delete`): one entry at a time.
///
/// Every send starts with `GET /transactions/:id` and a comparison with the
/// version the phone last saw (`base_snapshot`, plan 7), so a change made in
/// the web app is never silently overwritten or deleted:
///
/// - the same: the phone's change is sent,
/// - different: nothing is sent, the entry becomes `needs_attention` and the
///   user decides (resolve screen),
/// - 404: it was deleted in the web app. A delete is then done; a change asks
///   "re-create or discard?".
///
/// Repeating a PATCH or a DELETE is safe, so these sends have no "unclear"
/// state like a create has. If an answer was lost, the next check sees that the
/// server already holds the phone's version (or has no such entry) and finishes
/// without sending again.
///
/// Sure cannot change an account (plan 1), so moving an entry is: check, delete
/// the old transaction, create a new one with a fresh `external_id` (plan 6.4
/// rule 3). A changed half of a transfer is handled the same way (M7).
class EntryChangeUploader {
  EntryChangeUploader(
    this._client,
    this._entries,
    this._creator,
    this._merchants,
    this._tags, {
    SafeLogger? logger,
    DateTime Function()? clock,
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final SureApiClient _client;
  final EntriesRepository _entries;

  /// Creates the new transaction of a move, and reads the accounts again a few
  /// seconds after a change.
  final EntryUploader _creator;

  /// Makes a merchant the user typed before the change is sent.
  final MerchantCreator _merchants;

  /// Makes the tags the user created on the phone (issue #61).
  final TagCreator _tags;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// Sends the change or the delete of [localId]. Does nothing for an entry in
  /// another state.
  Future<UploadOutcome> push(String localId, ServerSession session) async {
    final entry = await _entries.byId(localId);
    if (entry == null ||
        (entry.syncState != SyncState.pendingUpdate &&
            entry.syncState != SyncState.pendingDelete)) {
      return const UploadOutcome(UploadStatus.skipped);
    }
    final serverId = entry.serverId;
    if (serverId == null) {
      // A delete of an entry the server has never been asked about: nothing to
      // delete there. (The queue sends the create first when it was unclear.)
      if (entry.syncState == SyncState.pendingDelete &&
          entry.attempt == SendAttempt.none) {
        await _entries.removeLocal(localId);
        return const UploadOutcome(UploadStatus.sent);
      }
      return const UploadOutcome(UploadStatus.skipped);
    }

    final deleting = entry.syncState == SyncState.pendingDelete;
    await _entries.markAttemptStarted(localId);
    final current = await _client.fetchTransaction(
      session.choice.address,
      session.apiKey,
      serverId,
    );
    final ApiTransaction server;
    switch (current) {
      case ApiErr(:final failure):
        if (failure.kind == ApiFailureKind.notFound) {
          // A move that stopped right after its DELETE: the old transaction is
          // gone because the phone deleted it. Finish the move.
          if (!deleting && entry.externalId != null) {
            return _finishMove(entry, session);
          }
          return _goneOnServer(entry, deleting);
        }
        return _failed(entry, failure, deleting: deleting);
      case ApiOk(:final value):
        server = value;
    }
    final version = ServerVersion.fromMap(server.toSnapshot())!;
    final base = entry.serverVersion;

    if (deleting) {
      // Plan 6.2 step 4: changed in the web app means "delete anyway?".
      if (base != null && !base.sameAs(version)) {
        await _entries.markChangedOnServer(
          localId,
          EntryError.deleteConflict,
          server,
        );
        _log.log(LogEvent.entryNeedsAttention, count: 1);
        return const UploadOutcome(
          UploadStatus.needsDecision,
          code: EntryError.deleteConflict,
        );
      }
      return _delete(entry, serverId, session);
    }

    // The server already holds what the phone wants (a lost answer, or an edit
    // that undid itself): nothing to send.
    if (entry.matches(version)) {
      // The entry itself is on the server as the phone has it; a split the
      // phone made is what is still to be sent.
      if (entry.hasPendingSplit) return _split(entry, serverId, session);
      await _entries.markSyncedWith(localId, server);
      _log.log(LogEvent.entrySent, count: 1);
      return const UploadOutcome(UploadStatus.sent);
    }
    if (base != null && !base.sameAs(version)) {
      await _entries.markChangedOnServer(localId, EntryError.conflict, server);
      _log.log(LogEvent.entryNeedsAttention, count: 1);
      return const UploadOutcome(
        UploadStatus.needsDecision,
        code: EntryError.conflict,
      );
    }
    // A transfer half is never changed in place: the phone replaces it (delete
    // the old half, create a new one), which works whether or not Sure has
    // matched the pair as a transfer meanwhile (plan 6.5, last row).
    if (entry.accountId != version.accountId || entry.isTransferHalf) {
      return _move(entry, serverId, session);
    }
    return _patch(entry, serverId, session);
  }

  Future<UploadOutcome> _patch(
    Entry first,
    String serverId,
    ServerSession session,
  ) async {
    // A merchant the user typed is made first. Nothing of the change has been
    // sent yet, and making a merchant can be repeated safely.
    var entry = first;
    if (entry.tagIds.isNotEmpty) {
      final stop = await _tags.ensure(entry, session, before: SendAttempt.none);
      if (stop != null) return stop;
      final fresh = await _entries.byId(entry.localId);
      if (fresh == null || fresh.syncState != SyncState.pendingUpdate) {
        return const UploadOutcome(UploadStatus.skipped);
      }
      entry = fresh;
    }
    if (entry.newMerchantName != null) {
      final stop = await _merchants.ensure(
        entry,
        session,
        before: SendAttempt.none,
      );
      if (stop != null) return stop;
      final fresh = await _entries.byId(entry.localId);
      if (fresh == null || fresh.syncState != SyncState.pendingUpdate) {
        return const UploadOutcome(UploadStatus.skipped);
      }
      entry = fresh;
    }
    final result = await _client.updateTransaction(
      session.choice.address,
      session.apiKey,
      serverId,
      UpdateTransactionRequest(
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
      case ApiErr(:final failure):
        if (failure.kind == ApiFailureKind.notFound) {
          return _goneOnServer(entry, false);
        }
        return _failed(entry, failure, deleting: false);
      case ApiOk(:final value):
        _creator.scheduleBalanceRefresh(session);
        final settled = await _entries.settleUpdated(entry, value);
        if (settled == Settled.differs) {
          _log.log(LogEvent.entryNeedsAttention, count: 1);
          return const UploadOutcome(
            UploadStatus.differs,
            code: EntryError.differsFromServer,
          );
        }
        _log.log(LogEvent.entryEdited, count: 1);
        // A split made on the phone goes up right after its entry.
        if (settled == Settled.synced) {
          final after = await _entries.byId(entry.localId);
          if (after != null &&
              after.syncState == SyncState.pendingUpdate &&
              after.hasPendingSplit) {
            return _split(after, value.id, session);
          }
        }
        return const UploadOutcome(UploadStatus.sent);
    }
  }

  /// Sends the split a phone made, for an entry the server holds in the
  /// phone's version (`POST /transactions/:id/split`, plan 14 "Split entries").
  ///
  /// The split request is not repeated blindly: Sure answers a second one with
  /// HTTP 422 ("already split"), so a 422 is answered by reading the split.
  /// Parts that are the ones the phone wanted mean the first request did work
  /// (its answer was lost); anything else is the user's to look at. Nothing is
  /// ever sent twice, and no entry is dropped.
  Future<UploadOutcome> _split(
    Entry entry,
    String serverId,
    ServerSession session,
  ) async {
    final lines = entry.splitLines!;
    final result = await _client.createSplit(
      session.choice.address,
      session.apiKey,
      serverId,
      SplitRequest(
        parts: [
          for (final l in lines)
            (
              amountText: SplitLines.sureAmount(
                l,
                entry.currency,
                income: entry.isCredit,
              ),
              categoryId: l.categoryId,
            ),
        ],
        tagIds: entry.tagIds,
      ),
    );
    switch (result) {
      case ApiOk(:final value):
        return _splitDone(entry, value, session);
      case ApiErr(:final failure):
        if (failure.kind == ApiFailureKind.rejected) {
          return _splitRefused(entry, serverId, session);
        }
        if (failure.kind == ApiFailureKind.notFound) {
          return _goneOnServer(entry, false);
        }
        return _failed(entry, failure, deleting: false);
    }
  }

  /// Sure said no to the split. Is there a split of this transaction already,
  /// and is it the one the phone wanted?
  Future<UploadOutcome> _splitRefused(
    Entry entry,
    String serverId,
    ServerSession session,
  ) async {
    final read = await _client.fetchSplit(
      session.choice.address,
      session.apiKey,
      serverId,
    );
    switch (read) {
      case ApiOk(:final value):
        final theirs = [
          for (final p in value.parts)
            if (p.categoryId != null)
              SplitLine(categoryId: p.categoryId!, cents: p.amountCents),
        ];
        if (theirs.length == value.parts.length &&
            SplitLines.sameParts(entry.splitLines!, theirs)) {
          return _splitDone(entry, value, session);
        }
        await _entries.markNeedsAttention(
          entry.localId,
          EntryError.splitDiffers,
          keepAttempt: true,
        );
        _log.log(LogEvent.entryNeedsAttention, count: 1);
        return const UploadOutcome(
          UploadStatus.differs,
          code: EntryError.splitDiffers,
        );
      case ApiErr(:final failure):
        if (failure.kind == ApiFailureKind.notFound) {
          // No split on the server: Sure refused to make one.
          await _entries.markNeedsAttention(
            entry.localId,
            EntryError.splitRefused,
            keepAttempt: true,
          );
          _log.log(LogEvent.entryNeedsAttention, count: 1);
          return const UploadOutcome(
            UploadStatus.rejected,
            code: EntryError.splitRefused,
          );
        }
        // Could not find out: the entry keeps waiting and asks again next time.
        return _failed(entry, failure, deleting: false);
    }
  }

  Future<UploadOutcome> _splitDone(
    Entry entry,
    ApiSplit split,
    ServerSession session,
  ) async {
    _creator.scheduleBalanceRefresh(session);
    await _entries.markSplitSent(entry.localId, split.parts);
    _log.log(LogEvent.entrySplit, count: 1);
    return const UploadOutcome(UploadStatus.sent);
  }

  Future<UploadOutcome> _delete(
    Entry entry,
    String serverId,
    ServerSession session,
  ) async {
    final result = await _client.deleteTransaction(
      session.choice.address,
      session.apiKey,
      serverId,
    );
    switch (result) {
      case ApiErr(:final failure):
        if (failure.kind == ApiFailureKind.notFound) {
          return _goneOnServer(entry, true);
        }
        return _failed(entry, failure, deleting: true);
      case ApiOk():
        _creator.scheduleBalanceRefresh(session);
        await _entries.removeLocal(entry.localId);
        _log.log(LogEvent.entryDeleted, count: 1);
        return const UploadOutcome(UploadStatus.sent);
    }
  }

  /// Plan 6.5, "account change = delete + create": the old transaction is
  /// deleted, then the entry is created again in the new account with a fresh
  /// `external_id`. The fresh id is written to the row before the DELETE
  /// (`beginMove`) and the row becomes a plain waiting create in one step after
  /// it; an app stop in between is recognised at the next check (`push`, the
  /// 404 branch) and the move is finished.
  Future<UploadOutcome> _move(
    Entry entry,
    String serverId,
    ServerSession session,
  ) async {
    await _entries.beginMove(entry.localId);
    final result = await _client.deleteTransaction(
      session.choice.address,
      session.apiKey,
      serverId,
    );
    switch (result) {
      case ApiErr(:final failure):
        // 404 here is fine too: the old one is gone, which is what the move
        // needs.
        if (failure.kind != ApiFailureKind.notFound) {
          return _failed(entry, failure, deleting: false);
        }
      case ApiOk():
        break;
    }
    return _finishMove(entry, session);
  }

  /// The old transaction is gone: the row becomes a waiting create in the new
  /// account, and it is sent.
  Future<UploadOutcome> _finishMove(Entry entry, ServerSession session) async {
    _creator.scheduleBalanceRefresh(session);
    await _entries.startMove(entry.localId);
    _log.log(LogEvent.entryEdited, count: 1);
    return _creator.upload(entry.localId, session);
  }

  /// HTTP 404: the entry is gone on the server. A delete is finished by that; a
  /// change needs the user (plan 6.3).
  Future<UploadOutcome> _goneOnServer(Entry entry, bool deleting) async {
    if (deleting) {
      await _entries.removeLocal(entry.localId);
      _log.log(LogEvent.entryDeleted, count: 1);
      return const UploadOutcome(UploadStatus.sent);
    }
    await _entries.markGoneOnServer(entry.localId);
    _log.log(LogEvent.entryNeedsAttention, count: 1);
    return const UploadOutcome(
      UploadStatus.needsDecision,
      code: EntryError.goneOnServer,
    );
  }

  Future<UploadOutcome> _failed(
    Entry entry,
    ApiFailure failure, {
    required bool deleting,
  }) async {
    final id = entry.localId;
    switch (failure.kind) {
      case ApiFailureKind.unauthorized:
        await _entries.markNotSent(
          id,
          EntryError.unauthorized,
          attempt: entry.attempt,
        );
        _log.log(LogEvent.entryNotSent, count: 1);
        return const UploadOutcome(
          UploadStatus.unauthorized,
          code: EntryError.unauthorized,
        );
      case ApiFailureKind.forbidden:
        final code = failure.errorCode == EntryError.insufficientScope
            ? EntryError.insufficientScope
            : EntryError.forbidden;
        await _entries.markNotSent(id, code, attempt: entry.attempt);
        _log.log(LogEvent.entryNotSent, count: 1);
        return UploadOutcome(UploadStatus.forbidden, code: code);
      case ApiFailureKind.rateLimited:
        await _entries.markNotSent(
          id,
          EntryError.rateLimited,
          attempt: entry.attempt,
        );
        _log.log(LogEvent.entryNotSent, count: 1);
        return UploadOutcome(
          UploadStatus.rateLimited,
          code: EntryError.rateLimited,
          retryAfter: failure.retryAfter,
        );
      case ApiFailureKind.redirected:
        await _entries.markNotSent(
          id,
          EntryError.redirected,
          attempt: entry.attempt,
        );
        _log.log(LogEvent.entryNotSent, count: 1);
        return const UploadOutcome(
          UploadStatus.failed,
          code: EntryError.redirected,
        );
      case ApiFailureKind.rejected:
        // A refused delete keeps the user's wish: "try again" deletes again.
        final code = deleting
            ? EntryError.deleteRejected
            : (failure.errorCode ?? 'rejected');
        await _entries.markNeedsAttention(id, code, keepAttempt: true);
        _log.log(LogEvent.entryNeedsAttention, count: 1);
        return UploadOutcome(UploadStatus.rejected, code: code);
      case ApiFailureKind.serverError:
        return _serverError(entry, EntryError.serverError, deleting);
      case ApiFailureKind.unexpected:
      case ApiFailureKind.notFound:
        return _serverError(entry, EntryError.unexpected, deleting);
      case ApiFailureKind.network:
      case ApiFailureKind.timeout:
        // Repeating a change is safe, so there is nothing unclear to lock.
        // Being offline is no reason to give up (plan 6.3).
        final code = failure.kind == ApiFailureKind.network
            ? EntryError.network
            : EntryError.timeout;
        await _entries.markNotSent(id, code, attempt: entry.attempt);
        _log.log(LogEvent.entryNotSent, count: 1);
        return UploadOutcome(UploadStatus.uncertain, code: code);
    }
  }

  /// HTTP 5xx or an unreadable answer. Counted like the ones of a create (plan
  /// 6.3): the third in a row, each within a day of the one before, stops the
  /// automatic sending and asks the user.
  Future<UploadOutcome> _serverError(
    Entry entry,
    String code,
    bool deleting,
  ) async {
    final last = entry.lastAttemptAt;
    final inARow =
        last != null &&
        _clock().difference(last) < EntryUploader.serverErrorWindow &&
        (entry.lastError == EntryError.serverError ||
            entry.lastError == EntryError.unexpected);
    final count = (inARow ? entry.attemptCount : 0) + 1;
    await _entries.markServerErrorCount(entry.localId, code, count);
    if (count >= EntryUploader.maxServerErrors) {
      await _entries.markNeedsAttention(
        entry.localId,
        deleting ? EntryError.serverErrorDelete : EntryError.serverErrorUpdate,
        keepAttempt: true,
      );
      _log.log(LogEvent.entryNeedsAttention, count: 1);
      return UploadOutcome(
        UploadStatus.gaveUp,
        code: deleting
            ? EntryError.serverErrorDelete
            : EntryError.serverErrorUpdate,
      );
    }
    _log.log(LogEvent.entryNotSent, count: 1);
    return UploadOutcome(UploadStatus.uncertain, code: code);
  }
}
