import '../api/api_lookups.dart';
import '../api/api_result.dart';
import '../api/sure_api_client.dart';
import '../data/repo/entries_repository.dart';
import '../data/repo/lookups_repository.dart';
import '../domain/entry.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';
import 'entry_uploader.dart';

/// Makes the merchant a user typed on the server before the transaction that
/// uses it is sent (plan 6.2 step 4, decision Q7).
///
/// Sure 0.7.6 only makes merchants from a CSV upload, and it finds or creates
/// by name. So repeating this is always safe, there is no "unclear" state, and
/// no transaction has been sent when it fails.
class MerchantCreator {
  MerchantCreator(
    this._client,
    this._entries,
    this._lookups, {
    SafeLogger? logger,
    DateTime Function()? clock,
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final SureApiClient _client;
  final EntriesRepository _entries;
  final LookupsRepository _lookups;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// Makes sure the merchant of [entry] exists. Returns null when the entry is
  /// ready to be sent (it has no new merchant, or the merchant now exists and
  /// the row points at it). Otherwise the entry was not touched except for the
  /// reason written to it, and the outcome says why the send stops.
  ///
  /// [before] is the entry's unclear-state, which a clear refusal must not
  /// change (plan 6.4 rule 3).
  Future<UploadOutcome?> ensure(
    Entry entry,
    ServerSession session, {
    required SendAttempt before,
  }) async {
    final name = entry.newMerchantName;
    if (name == null) return null;

    final made = await _client.createMerchant(
      session.choice.address,
      session.apiKey,
      name,
    );
    ApiMerchant? merchant;
    switch (made) {
      case ApiErr(:final failure):
        return _failed(entry, failure, before);
      case ApiOk(:final value):
        merchant = value.merchants.isEmpty ? null : value.merchants.first;
    }
    if (merchant == null) {
      // Sure skipped it: the family already has a merchant of that name. Look it
      // up in the list.
      final list = await _client.fetchMerchants(
        session.choice.address,
        session.apiKey,
      );
      switch (list) {
        case ApiErr(:final failure):
          return _failed(entry, failure, before);
        case ApiOk(:final value):
          await _lookups.replaceMerchantsFromServer(value, _clock());
          merchant = [
            for (final m in value)
              if (m.name == name) m,
          ].firstOrNull;
      }
    }
    if (merchant == null) {
      // Sure neither made it nor has it: the user decides what to do.
      await _entries.markNeedsAttention(
        entry.localId,
        EntryError.merchantRejected,
        attempt: before,
      );
      _log.log(LogEvent.entryNeedsAttention, count: 1);
      return const UploadOutcome(
        UploadStatus.rejected,
        code: EntryError.merchantRejected,
      );
    }
    await _lookups.addMerchant(merchant, _clock());
    await _entries.merchantCreated(entry.localId, name, merchant.id);
    _log.log(LogEvent.merchantCreated, count: 1);
    return null;
  }

  Future<UploadOutcome> _failed(
    Entry entry,
    ApiFailure failure,
    SendAttempt before,
  ) async {
    final id = entry.localId;
    switch (failure.kind) {
      case ApiFailureKind.unauthorized:
        await _entries.markNotSent(
          id,
          EntryError.unauthorized,
          attempt: before,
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
        await _entries.markNotSent(id, code, attempt: before);
        _log.log(LogEvent.entryNotSent, count: 1);
        return UploadOutcome(UploadStatus.forbidden, code: code);
      case ApiFailureKind.rateLimited:
        await _entries.markNotSent(id, EntryError.rateLimited, attempt: before);
        _log.log(LogEvent.entryNotSent, count: 1);
        return UploadOutcome(
          UploadStatus.rateLimited,
          code: EntryError.rateLimited,
          retryAfter: failure.retryAfter,
        );
      case ApiFailureKind.redirected:
        await _entries.markNotSent(id, EntryError.redirected, attempt: before);
        _log.log(LogEvent.entryNotSent, count: 1);
        return const UploadOutcome(
          UploadStatus.failed,
          code: EntryError.redirected,
        );
      case ApiFailureKind.rejected:
        // Sure refused the CSV (for example a name it does not accept).
        await _entries.markNeedsAttention(
          id,
          EntryError.merchantRejected,
          attempt: before,
        );
        _log.log(LogEvent.entryNeedsAttention, count: 1);
        return const UploadOutcome(
          UploadStatus.rejected,
          code: EntryError.merchantRejected,
        );
      case ApiFailureKind.network:
      case ApiFailureKind.timeout:
        // Offline: nothing was sent for the transaction, the entry just waits.
        await _entries.markNotSent(id, EntryError.offline, attempt: before);
        return const UploadOutcome(
          UploadStatus.uncertain,
          code: EntryError.network,
        );
      case ApiFailureKind.serverError:
      case ApiFailureKind.unexpected:
      case ApiFailureKind.notFound:
        // Not an answer Sure gives. Nothing was created for the transaction;
        // this is tried again at the next trigger. The code tells the queue to
        // skip the account's other entries in this run, like a server error.
        await _entries.markNotSent(
          id,
          EntryError.merchantUnavailable,
          attempt: before,
        );
        _log.log(LogEvent.entryNotSent, count: 1);
        return const UploadOutcome(
          UploadStatus.uncertain,
          code: EntryError.serverError,
        );
    }
  }
}
