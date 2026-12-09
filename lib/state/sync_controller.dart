import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repo/entries_repository.dart';
import '../domain/date_period.dart';
import '../domain/entry.dart';
import '../security/safe_logger.dart';
import '../sync/budgets_sync.dart';
import '../sync/connection_service.dart';
import '../sync/entry_uploader.dart';
import '../sync/queue_sync.dart';
import '../sync/transactions_sync.dart';
import 'connection_controller.dart';

/// How "Load older" ended (issue #19).
enum OlderResult {
  /// The month was downloaded and has entries.
  loaded,

  /// The month was downloaded; the server has nothing in it.
  empty,

  /// The server could not be reached (or the phone is not connected).
  offline,

  /// Anything else went wrong: key, family, server answer. Nothing changed.
  problem,

  /// No account is chosen, so there is nothing to ask for.
  noAccounts,
}

/// Decides WHEN waiting entries are sent and the month is downloaded, and makes
/// sure only one run happens at a time (plan 6.1 and 6.3).
///
/// Triggers: app start and resume, right after saving, editing or deleting an
/// entry, pull down on the home or history screen, "Try again now", and the
/// in-session retry timer. A trigger during a running sync sets a "run again
/// when done" flag, so an entry saved while the queue is busy is never missed.
///
/// What a run does: first it sends what waits; then, when the trigger asked for
/// it (start, resume at most once per 60 s, pull down), it downloads the
/// current month (plan 6.2 step 5). Saving, editing and deleting only send.
///
/// Retries: when the server cannot be reached, the queue is tried again after
/// 10 s, 30 s and 2 min (plan 6.3), then it waits for the next trigger. The
/// timer is cancelled when the app goes to the background.
class SyncController extends ChangeNotifier {
  SyncController(
    this._connection,
    this._entries,
    this._queue,
    this._uploader,
    this._downloader, {
    this._budgets,
    SafeLogger? logger,
    DateTime Function()? clock,
    this.downloadThrottle = const Duration(seconds: 60),
    this.retryDelays = const [
      Duration(seconds: 10),
      Duration(seconds: 30),
      Duration(minutes: 2),
    ],
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final ConnectionController _connection;
  final EntriesRepository _entries;
  final QueueSync _queue;
  final EntryUploader _uploader;
  final TransactionsSync _downloader;

  /// Issue #18: what is left of the budgets. Null where the feature is off.
  final BudgetsSync? _budgets;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// A resume downloads the month only if the last download is at least this
  /// old (plan 6.1: at most once per 60 s).
  final Duration downloadThrottle;

  /// How long to wait before each automatic retry in one session.
  final List<Duration> retryDelays;

  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;
  bool _syncing = false;
  Timer? _retryTimer;
  int _retryIndex = 0;
  QueueStop _lastStop = QueueStop.none;

  /// Some trigger asked for the month to be downloaded in the next run.
  bool _wantDownload = false;

  /// The pull down asked for the older months to be read again too (issue
  /// #70). Cleared by the next download that runs.
  bool _wantOlderRefresh = false;
  DateTime? _lastDownloadAt;

  /// The last download had a problem (for example the connection broke), so
  /// the next run should try it again.
  ConnectionOutcome? _lastDownloadStop;

  /// A queue run is going on right now.
  bool get isSyncing => _syncing;

  /// How the last download of the month ended: null when it went well (or
  /// there was none yet).
  ConnectionOutcome? get lastDownloadStop => _lastDownloadStop;

  /// Why the last run stopped early, or [QueueStop.none].
  QueueStop get lastStop => _lastStop;

  /// Sends the waiting entries now. Safe to call from anywhere at any time:
  /// the returned future completes when the queue is quiet again (including a
  /// run that was asked for while another was running). Never throws.
  ///
  /// [fromTimer] is only for the retry timer; every other trigger starts the
  /// series of retries from the beginning. [download] also downloads the
  /// current month after sending (start, resume, pull down).
  Future<void> syncNow({bool fromTimer = false, bool download = false}) {
    if (_disposed) return Future.value();
    if (download) _wantDownload = true;
    if (!fromTimer) {
      _retryTimer?.cancel();
      _retryIndex = 0;
    }
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _loop();
  }

  Future<void> _loop() async {
    try {
      do {
        _again = false;
        await _once();
      } while (_again && !_disposed);
    } catch (e, s) {
      // The entries are in the database whatever happens here. Only the type
      // of the error is logged.
      _log.log(LogEvent.uiError, error: e, stack: s);
    } finally {
      _running = null;
      _setSyncing(false);
    }
  }

  Future<void> _once() async {
    final download = _wantDownload;
    _wantDownload = false;
    final pending = await _entries.countPending();
    if (pending == 0 && !download) {
      _lastStop = QueueStop.none;
      return;
    }
    // Only the month to download, nothing to send: no new probe of the server
    // and no retry timers. If the phone is not connected, nothing is lost; the
    // next start, resume or pull down tries again.
    if (pending == 0 && _connection.phase != ConnectionPhase.connected) {
      _lastStop = QueueStop.none;
      return;
    }
    _setSyncing(true);
    final opening = await _connection.openSession();
    final session = opening.session;
    if (session == null) {
      final code = notConnectedCode(opening.phase);
      await _entries.recordNotSent([
        for (final entry in await _entries.loadPending()) entry.localId,
      ], code);
      _lastStop = QueueStop.none;
      if (opening.phase == ConnectionPhase.offline && pending > 0) {
        // The retry also downloads, if this run was asked to.
        if (download) _wantDownload = true;
        _scheduleRetry();
      }
      return;
    }

    var stop = QueueStop.none;
    if (pending > 0) {
      final report = await _queue.run(session);
      stop = report.stop;
      _lastStop = stop;
      switch (stop) {
        case QueueStop.unauthorized:
        case QueueStop.forbidden:
          // Let the home screen show the red "key problem" card too.
          await _connection.checkConnection(force: true);
        case QueueStop.network:
          // The connection broke after it had been checked (plan 9.1): find out
          // what is true now, so the home screen does not say "connected" while
          // the entries cannot be sent. Then try again soon.
          await _connection.checkConnection(force: true);
          // The retry also downloads, if this run was asked to.
          if (download) _wantDownload = true;
          _scheduleRetry();
        case QueueStop.none:
        case QueueStop.rateLimited:
        case QueueStop.serverProblem:
          break;
      }
    } else {
      _lastStop = QueueStop.none;
    }

    // Plan 6.2 step 5: the month comes after the upload, only if the upload did
    // not run into a problem with the connection or the key.
    if (download && stop == QueueStop.none) await _download(session);
  }

  Future<void> _download(ServerSession session) async {
    final refreshOlder = _wantOlderRefresh;
    _wantOlderRefresh = false;
    final report = await _downloader.run(session, refreshOlder: refreshOlder);
    // A pull down whose download did not get through asks again next time.
    if (refreshOlder && report.stop != null) _wantOlderRefresh = true;
    _lastDownloadStop = report.stop;
    _lastDownloadAt = _clock();
    switch (report.stop) {
      case null:
        // Issue #18: after the month, what is left of the budgets. Whatever
        // happens there stays there.
        try {
          // The family's month, not the history's calendar month (#88).
          await _budgets?.run(session, await _downloader.familyPeriodNow());
        } catch (e, s) {
          _log.log(LogEvent.uiError, error: e, stack: s);
        }
      case ConnectionOutcome.keyRejected:
      case ConnectionOutcome.forbidden:
        await _connection.checkConnection(force: true);
      case ConnectionOutcome.offline:
        // Nothing is lost: the next start, resume or pull down downloads
        // again (no retry timer for a download alone).
        await _connection.checkConnection(force: true);
      case ConnectionOutcome.connected:
      case ConnectionOutcome.certificateProblem:
      case ConnectionOutcome.insecureAddress:
      case ConnectionOutcome.rateLimited:
      case ConnectionOutcome.serverProblem:
        break;
    }
    if (!_disposed) notifyListeners();
  }

  bool _olderBusy = false;

  /// "Load older" on the history (issue #19): downloads one month, view-only.
  /// One request series per call (the month's pages), and never two at once.
  /// Never throws.
  Future<OlderResult> loadOlderMonth(DatePeriod month) async {
    if (_disposed || _olderBusy) return OlderResult.problem;
    _olderBusy = true;
    try {
      final opening = await _connection.openSession();
      final session = opening.session;
      if (session == null) {
        return opening.phase == ConnectionPhase.offline
            ? OlderResult.offline
            : OlderResult.problem;
      }
      final accounts = await _downloader.hasChosenAccounts();
      if (!accounts) return OlderResult.noAccounts;
      final report = await _downloader.runOlder(session, month);
      switch (report.stop) {
        case null:
          return report.found == 0 ? OlderResult.empty : OlderResult.loaded;
        case ConnectionOutcome.offline:
          return OlderResult.offline;
        case ConnectionOutcome.keyRejected:
        case ConnectionOutcome.forbidden:
          await _connection.checkConnection(force: true);
          return OlderResult.problem;
        case ConnectionOutcome.connected:
        case ConnectionOutcome.certificateProblem:
        case ConnectionOutcome.insecureAddress:
        case ConnectionOutcome.rateLimited:
        case ConnectionOutcome.serverProblem:
          return OlderResult.problem;
      }
    } catch (e, s) {
      _log.log(LogEvent.uiError, error: e, stack: s);
      return OlderResult.problem;
    } finally {
      _olderBusy = false;
    }
  }

  /// The pull-down and "Check again": ask the server about the connection
  /// (and refresh the categories), then send what is waiting and download the
  /// current month and the older months the phone keeps (issue #70).
  Future<void> refresh() async {
    _wantOlderRefresh = true;
    try {
      await _connection.checkConnection(force: true, refreshLookups: true);
    } catch (e, s) {
      _log.log(LogEvent.uiError, error: e, stack: s);
    }
    await syncNow(download: true);
  }

  /// The app came back to the foreground: check the connection (at most once
  /// per 60 s, plan 6.1), send what is waiting, and download the month unless
  /// that happened less than 60 s ago.
  Future<void> appResumed() async {
    try {
      await _connection.checkConnection();
    } catch (e, s) {
      // Called without anyone waiting for it: nothing may escape.
      _log.log(LogEvent.uiError, error: e, stack: s);
    }
    final last = _lastDownloadAt;
    final due = last == null || _clock().difference(last) >= downloadThrottle;
    await syncNow(download: due || _lastDownloadStop != null);
  }

  /// The app went to the background: no more waiting timers (plan 6.3). The
  /// entries stay safely in the database.
  void appPaused() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _scheduleRetry() {
    if (_disposed || _retryIndex >= retryDelays.length) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(retryDelays[_retryIndex++], () {
      _retryTimer = null;
      unawaited(syncNow(fromTimer: true)); // keeps the download request
    });
  }

  void _setSyncing(bool value) {
    if (_syncing == value) return;
    _syncing = value;
    if (!_disposed) notifyListeners();
  }

  /// The `last_error` code for a send that could not start because the phone
  /// is not connected.
  static String notConnectedCode(ConnectionPhase phase) {
    switch (phase) {
      case ConnectionPhase.offline:
      // Nothing was sent, and it is sent once the address works again.
      case ConnectionPhase.certificateProblem:
      case ConnectionPhase.insecureAddress:
        return EntryError.offline;
      case ConnectionPhase.noKey:
      case ConnectionPhase.keyRejected:
      case ConnectionPhase.forbidden:
        return EntryError.keyProblem;
      case ConnectionPhase.wrongFamily:
        return EntryError.wrongFamily;
      case ConnectionPhase.rateLimited:
        return EntryError.rateLimited;
      case ConnectionPhase.serverProblem:
      case ConnectionPhase.loading:
      case ConnectionPhase.unchecked:
      case ConnectionPhase.connected:
      case ConnectionPhase.storageError:
      case ConnectionPhase.databaseError:
        return EntryError.serverProblem;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    _uploader.dispose();
    super.dispose();
  }
}
