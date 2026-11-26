import '../api/api_lookups.dart';
import '../api/api_result.dart';
import '../api/sure_api_client.dart';
import '../data/repo/entries_repository.dart';
import '../data/repo/lookups_repository.dart';
import '../domain/entry.dart';
import '../domain/tag.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';
import 'entry_uploader.dart';

/// Makes the tags the user created on the phone on the server before the
/// transaction that uses them is sent (issue #61, like the merchants of plan
/// 6.2 step 4).
///
/// A tag made on the phone has a local id; every entry, draft and shortcut that
/// uses it holds that id. When the server has the tag, the local id is replaced
/// by the server's everywhere in one database transaction
/// (`LookupsRepository.pendingTagCreated`).
///
/// Repeating this is safe: Sure refuses a second tag of the same name (422), and
/// then the name is looked up in the family's list and that tag is used. No
/// transaction has been sent when this fails, so no "unclear" state is possible.
class TagCreator {
  TagCreator(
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

  /// Makes sure every tag of [entry] exists on the server. Returns null when the
  /// entry is ready to be sent (it has no new tag, or each one now exists and
  /// the rows point at it; the caller reads the entry again). Otherwise the
  /// outcome says why the send stops.
  ///
  /// [before] is the entry's unclear-state, which a clear refusal must not
  /// change (plan 6.4 rule 3).
  Future<UploadOutcome?> ensure(
    Entry entry,
    ServerSession session, {
    required SendAttempt before,
  }) async {
    final pending = await _lookups.pendingTagsAmong(entry.tagIds);
    for (final tag in pending) {
      final stop = await _create(entry, tag, session, before);
      if (stop != null) return stop;
    }
    return null;
  }

  Future<UploadOutcome?> _create(
    Entry entry,
    EntryTag tag,
    ServerSession session,
    SendAttempt before,
  ) async {
    final address = session.choice.address;
    final made = await _client.createTag(
      address,
      session.apiKey,
      tag.name,
      tag.color ?? tagColorFor(tag.name),
    );
    ApiTag? created;
    switch (made) {
      case ApiOk(:final value):
        created = value;
      case ApiErr(:final failure):
        if (failure.kind != ApiFailureKind.rejected) {
          return _failed(entry, failure, before);
        }
        // The family already has a tag of that name (or Sure dislikes this
        // one): look the name up in the list.
        final list = await _client.fetchTags(address, session.apiKey);
        switch (list) {
          case ApiErr(:final failure):
            return _failed(entry, failure, before);
          case ApiOk(:final value):
            await _lookups.replaceTagsFromServer(value, _clock());
            // Sure's own check is case-sensitive, so the same name is the one
            // that was refused; a tag that differs only in case is a second
            // choice for a name the phone matched loosely.
            created =
                value.where((t) => t.name == tag.name).firstOrNull ??
                value
                    .where(
                      (t) =>
                          t.name.trim().toLowerCase() == tag.name.toLowerCase(),
                    )
                    .firstOrNull;
        }
    }
    if (created == null) {
      await _entries.markNeedsAttention(
        entry.localId,
        EntryError.tagRejected,
        attempt: before,
      );
      _log.log(LogEvent.entryNeedsAttention, count: 1);
      return const UploadOutcome(
        UploadStatus.rejected,
        code: EntryError.tagRejected,
      );
    }
    await _lookups.pendingTagCreated(tag.id, created, _clock());
    _log.log(LogEvent.tagCreated, count: 1);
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
      case ApiFailureKind.network:
      case ApiFailureKind.timeout:
        // Offline: nothing was sent for the transaction, the entry just waits.
        await _entries.markNotSent(id, EntryError.offline, attempt: before);
        return const UploadOutcome(
          UploadStatus.uncertain,
          code: EntryError.network,
        );
      case ApiFailureKind.rejected:
      case ApiFailureKind.serverError:
      case ApiFailureKind.unexpected:
      case ApiFailureKind.notFound:
        // Nothing was created for the transaction; tried again at the next
        // trigger, and the queue skips the account's other entries in this run.
        await _entries.markNotSent(
          id,
          EntryError.tagUnavailable,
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
