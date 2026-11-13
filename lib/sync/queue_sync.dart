import '../data/repo/accounts_repository.dart';
import '../data/repo/categories_repository.dart';
import '../data/repo/entries_repository.dart';
import '../domain/entry.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';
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
/// accounts and categories of waiting entries still exist, then sends the
/// `pending_create` entries oldest first, one request each.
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
    this._uploader, {
    SafeLogger? logger,
  }) : _log = logger ?? SafeLogger.instance;

  final EntriesRepository _entries;
  final AccountsRepository _accounts;
  final CategoriesRepository _categories;
  final EntryUploader _uploader;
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

    final pending = await _entries.loadPendingCreate();
    for (var i = 0; i < pending.length && stop == QueueStop.none; i++) {
      final entry = pending[i];
      if (failedAccounts.contains(entry.accountId)) continue;
      final outcome = await _uploader.upload(entry.localId, session);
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

  /// Plan 6.2 step 3: a waiting entry whose account or category is gone on the
  /// server is not sent. It becomes `needs_attention` (decision Q6: only
  /// deletions are asked about, renames are harmless because ids are stored).
  /// An account or category that is unknown to the phone counts as gone (for
  /// example after the user confirmed a different Sure family).
  Future<int> _checkReferences() async {
    final waiting = await _entries.loadPendingCreate();
    if (waiting.isEmpty) return 0;
    final accounts = {
      for (final a in await _accounts.loadAll()) a.id: a.isGone,
    };
    final categories = {
      for (final c in await _categories.loadAll()) c.id: c.isGone,
    };
    var count = 0;
    for (final entry in waiting) {
      final accountGone = accounts[entry.accountId] ?? true;
      final categoryId = entry.categoryId;
      final categoryGone =
          categoryId != null && (categories[categoryId] ?? true);
      if (!accountGone && !categoryGone) continue;
      await _entries.markNeedsAttention(
        entry.localId,
        accountGone ? EntryError.accountGone : EntryError.categoryGone,
        // An unclear earlier send may exist on the server: keep it locked.
        keepAttempt: true,
      );
      _log.log(LogEvent.entryNeedsAttention, count: 1);
      count++;
    }
    return count;
  }
}
