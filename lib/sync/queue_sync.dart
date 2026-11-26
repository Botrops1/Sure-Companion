import '../data/repo/accounts_repository.dart';
import '../data/repo/categories_repository.dart';
import '../data/repo/entries_repository.dart';
import '../data/repo/lookups_repository.dart';
import '../domain/entry.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';
import 'entry_changes.dart';
import 'entry_uploader.dart';

/// Why a queue run stopped before it had looked at every entry.
enum QueueStop {
  /// It went through every entry.
  none,

  /// HTTP 401: the key no longer works. Nothing else is tried.
  unauthorized,

  /// HTTP 403: the key may not write.
  forbidden,

  /// HTTP 429: the server asked us to wait.
  rateLimited,

  /// The connection broke (no answer). The remaining entries are untouched.
  network,

  /// The server answered with something that is not Sure's answer (for example
  /// a redirect), so it is not asked again in this run.
  serverProblem,
}

class QueueReport {
  const QueueReport({
    this.sent = 0,
    this.problems = 0,
    this.stop = QueueStop.none,
    this.retryAfter,
  });

  /// Entries the server has now.
  final int sent;

  /// Entries that became `needs_attention` in this run.
  final int problems;
  final QueueStop stop;

  /// From HTTP 429.
  final Duration? retryAfter;

  /// Worth trying again soon in the same session: the connection broke.
  bool get retryable => stop == QueueStop.network;
}

/// The upload part of the sync (plan 6.2 steps 3 and 4): checks that the
/// accounts and categories of waiting entries still exist, then sends what
/// waits, oldest first, one entry at a time: creates (`EntryUploader`), changes
/// and deletes of entries the server has (`EntryChangeUploader`).
///
/// It does not decide *when* to run (that is `SyncController`) and it never
/// runs twice at the same time (the controller makes sure of that).
///
/// Rules (plan 6.4): nothing is ever deleted; every problem is written to the
/// entry as `needs_attention`; a send that may have arrived is repeated with
/// the same `external_id`, never with a new one.
class QueueSync {
  QueueSync(
    this._entries,
    this._accounts,
    this._categories,
    this._lookups,
    this._uploader,
    this._changes, {
    SafeLogger? logger,
  }) : _log = logger ?? SafeLogger.instance;

  final EntriesRepository _entries;
  final AccountsRepository _accounts;
  final CategoriesRepository _categories;
  final LookupsRepository _lookups;
  final EntryUploader _uploader;
  final EntryChangeUploader _changes;
  final SafeLogger _log;

  Future<QueueReport> run(ServerSession session) async {
    _log.log(LogEvent.syncStart);
    await _entries.resolveStaleInFlight();
    var problems = await _checkReferences();

    var sent = 0;
    var stop = QueueStop.none;
    Duration? retryAfter;
    // A server error for one account does not stop entries of other accounts
    // (the account may just not be shared with full control, plan 1 Q4).
    final failedAccounts = <String>{};
    // Transfers (M7): the receiving half is held back while the half the money
    // leaves has not been sent in this run, or is in trouble. Otherwise a
    // problem could leave only the receiving half on the server, and that
    // account would show money that never left the other one.
    final heldTransfers = <String>{};

    final pending = await _entries.loadPending();
    for (var i = 0; i < pending.length && stop == QueueStop.none; i++) {
      final entry = pending[i];
      final group = entry.isTransferHalf ? entry.transferGroupId : null;
      if (entry.type == EntryType.transferIn &&
          group != null &&
          (heldTransfers.contains(group) || await _partnerInTrouble(entry))) {
        continue;
      }
      if (failedAccounts.contains(entry.accountId)) {
        if (entry.type == EntryType.transferOut && group != null) {
          heldTransfers.add(group);
        }
        continue;
      }
      final outcome = await _push(entry.localId, session);
      if (entry.type == EntryType.transferOut &&
          group != null &&
          outcome.status != UploadStatus.sent) {
        heldTransfers.add(group);
      }
      switch (outcome.status) {
        case UploadStatus.sent:
          sent++;
        case UploadStatus.skipped:
          break;
        case UploadStatus.unauthorized:
          stop = QueueStop.unauthorized;
        case UploadStatus.forbidden:
          stop = QueueStop.forbidden;
        case UploadStatus.rateLimited:
          stop = QueueStop.rateLimited;
          retryAfter = outcome.retryAfter;
        case UploadStatus.failed:
          stop = QueueStop.serverProblem;
        case UploadStatus.rejected:
        case UploadStatus.differs:
        case UploadStatus.needsDecision:
          // Only this entry has a problem; the others are still sent.
          problems++;
        case UploadStatus.gaveUp:
          problems++;
          failedAccounts.add(entry.accountId);
        case UploadStatus.uncertain:
          if (outcome.code == EntryError.serverError ||
              outcome.code == EntryError.unexpected) {
            failedAccounts.add(entry.accountId);
          } else {
            stop = QueueStop.network;
          }
      }
      if (stop != QueueStop.none) {
        // The entries after this one were not tried. Say why, so the list
        // shows more than "waiting". An unclear earlier send stays unclear.
        final reason = switch (stop) {
          QueueStop.network => EntryError.offline,
          QueueStop.unauthorized => EntryError.unauthorized,
          QueueStop.rateLimited => EntryError.rateLimited,
          QueueStop.serverProblem => EntryError.serverProblem,
          _ => null,
        };
        if (reason != null) {
          await _entries.recordNotSent([
            for (final rest in pending.skip(i + 1)) rest.localId,
          ], reason);
        }
      }
    }
    _log.log(LogEvent.syncDone, count: sent);
    return QueueReport(
      sent: sent,
      problems: problems,
      stop: stop,
      retryAfter: retryAfter,
    );
  }

  /// Sends what waits for one entry. What is sent depends on the entry as it is
  /// now (the reference check may just have stopped it):
  ///
  /// - waiting to be created: the create,
  /// - waiting to be deleted but never confirmed by the server (the send was
  ///   unclear): the create again, then the delete (plan 6.4 rule 4),
  /// - waiting to be changed or deleted: the change or delete.
  ///
  /// When the create answer shows that a change or a delete is waiting as well
  /// (the user edited the entry while the create was on its way, or moved it to
  /// another account), that goes up right away.
  Future<UploadOutcome> _push(String localId, ServerSession session) async {
    final entry = await _entries.byId(localId);
    if (entry == null) return const UploadOutcome(UploadStatus.skipped);
    UploadOutcome outcome;
    switch (entry.syncState) {
      case SyncState.pendingCreate:
        outcome = await _uploader.upload(localId, session);
      // Only when the earlier send is unclear is there anything on the server to
      // find first. A delete of an entry that was clearly never created is just
      // removed (EntryChangeUploader).
      case SyncState.pendingDelete
          when entry.serverId == null && entry.attempt != SendAttempt.none:
        outcome = await _uploader.upload(localId, session, forDelete: true);
      case SyncState.pendingUpdate:
      case SyncState.pendingDelete:
        return _changes.push(localId, session);
      case SyncState.synced:
      case SyncState.needsAttention:
        return const UploadOutcome(UploadStatus.skipped);
    }
    if (outcome.status != UploadStatus.sent) return outcome;
    final after = await _entries.byId(localId);
    if (after != null &&
        (after.syncState == SyncState.pendingUpdate ||
            after.syncState == SyncState.pendingDelete)) {
      return _changes.push(localId, session);
    }
    return outcome;
  }

  /// The other half of this transfer needs the user (plan 6.4 rule 6).
  Future<bool> _partnerInTrouble(Entry entry) async {
    final partner = await _entries.partnerOf(entry);
    return partner != null && partner.needsAttention;
  }

  /// Plan 6.2 step 3: a waiting entry whose account, category, tag or merchant
  /// is gone on the server is not sent. It becomes `needs_attention` (decision
  /// Q6: only deletions are asked about, renames are harmless because ids are
  /// stored). An account or category that is unknown to the phone counts as gone
  /// (for example after the user confirmed a different Sure family). A tag or
  /// merchant counts as gone only when the server stopped listing it: one the
  /// phone has never heard of may simply be newer than its 24-hour-old list (a
  /// tag made in the web app), and if it really does not exist Sure refuses the
  /// entry with a 422, which the user sees.
  Future<int> _checkReferences() async {
    final waiting = [
      for (final e in await _entries.loadPending())
        if (e.syncState != SyncState.pendingDelete) e,
    ];
    if (waiting.isEmpty) return 0;
    final accounts = {
      for (final a in await _accounts.loadAll()) a.id: a.isGone,
    };
    final categories = {
      for (final c in await _categories.loadAll()) c.id: c.isGone,
    };
    final tags = {for (final t in await _lookups.loadTags()) t.id: t.isGone};
    final merchants = {
      for (final m in await _lookups.loadMerchants()) m.id: m.isGone,
    };
    var count = 0;
    for (final entry in waiting) {
      final accountGone = accounts[entry.accountId] ?? true;
      // A split uses several categories: every part's category counts.
      final categoryGone = entry.categoryIds.any(
        (id) => categories[id] ?? true,
      );
      final tagGone = entry.tagIds.any((id) => tags[id] ?? false);
      final merchantId = entry.merchantId;
      final merchantGone =
          merchantId != null && (merchants[merchantId] ?? false);
      if (!accountGone && !categoryGone && !tagGone && !merchantGone) continue;
      await _entries.markNeedsAttention(
        entry.localId,
        accountGone
            ? EntryError.accountGone
            : categoryGone
            ? EntryError.categoryGone
            : tagGone
            ? EntryError.tagGone
            : EntryError.merchantGone,
        // An unclear earlier send may exist on the server: keep it locked.
        keepAttempt: true,
      );
      _log.log(LogEvent.entryNeedsAttention, count: 1);
      count++;
    }
    return count;
  }
}
