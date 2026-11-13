import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repo/entries_repository.dart';
import '../domain/entry.dart';
import '../security/safe_logger.dart';
import '../sync/entry_uploader.dart';
import '../sync/queue_sync.dart';
import 'connection_controller.dart';

/// Decides WHEN waiting entries are sent, and makes sure only one run happens
/// at a time (plan 6.1 and 6.3).
///
/// Triggers: app start and resume, right after saving an entry, pull down on
/// the home screen, "Try again now", and the in-session retry timer. A trigger
/// during a running sync sets a "run again when done" flag, so an entry saved
/// while the queue is busy is never missed.
///
/// Retries: when the server cannot be reached, the queue is tried again after
/// 10 s, 30 s and 2 min (plan 6.3), then it waits for the next trigger. The
/// timer is cancelled when the app goes to the background.
class SyncController extends ChangeNotifier {
  SyncController(
    this._connection,
    this._entries,
    this._queue,
    this._uploader, {
    SafeLogger? logger,
    this.retryDelays = const [
      Duration(seconds: 10),
      Duration(seconds: 30),
      Duration(minutes: 2),
    ],
  }) : _log = logger ?? SafeLogger.instance;

  final ConnectionController _connection;
  final EntriesRepository _entries;
  final QueueSync _queue;
  final EntryUploader _uploader;
  final SafeLogger _log;

  /// How long to wait before each automatic retry in one session.
  final List<Duration> retryDelays;

  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;
  bool _syncing = false;
  Timer? _retryTimer;
  int _retryIndex = 0;
  QueueStop _lastStop = QueueStop.none;

  /// A queue run is going on right now.
  bool get isSyncing => _syncing;

  /// Why the last run stopped early, or [QueueStop.none].
  QueueStop get lastStop => _lastStop;

  /// Sends the waiting entries now. Safe to call from anywhere at any time:
  /// the returned future completes when the queue is quiet again (including a
  /// run that was asked for while another was running). Never throws.
  ///
  /// [fromTimer] is only for the retry timer; every other trigger starts the
  /// series of retries from the beginning.
  Future<void> syncNow({bool fromTimer = false}) {
    if (_disposed) return Future.value();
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
    } catch (e) {
      // The entries are in the database whatever happens here. Only the type
      // of the error is logged.
      _log.log(LogEvent.uiError, error: e);
    } finally {
      _running = null;
      _setSyncing(false);
    }
  }

  Future<void> _once() async {
    if (await _entries.countPendingCreate() == 0) {
      _lastStop = QueueStop.none;
      return;
    }
    _setSyncing(true);
    final opening = await _connection.openSession();
    final session = opening.session;
    if (session == null) {
      final code = notConnectedCode(opening.phase);
      await _entries.recordNotSent([
        for (final entry in await _entries.loadPendingCreate()) entry.localId,
      ], code);
      _lastStop = QueueStop.none;
      if (opening.phase == ConnectionPhase.offline) _scheduleRetry();
      return;
    }

    final report = await _queue.run(session);
    _lastStop = report.stop;
    switch (report.stop) {
      case QueueStop.unauthorized:
      case QueueStop.forbidden:
        // Let the home screen show the red "key problem" card too.
        await _connection.checkConnection(force: true);
      case QueueStop.network:
        // The connection broke after it had been checked (plan 9.1): find out
        // what is true now, so the home screen does not say "connected" while
        // the entries cannot be sent. Then try again soon.
        await _connection.checkConnection(force: true);
        _scheduleRetry();
      case QueueStop.none:
      case QueueStop.rateLimited:
      case QueueStop.serverProblem:
        break;
    }
  }

  /// The pull-down and "Check again": ask the server about the connection
  /// (and refresh the categories), then send what is waiting.
  Future<void> refresh() async {
    try {
      await _connection.checkConnection(force: true, refreshLookups: true);
    } catch (e) {
      _log.log(LogEvent.uiError, error: e);
    }
    await syncNow();
  }

  /// The app came back to the foreground: check the connection (at most once
  /// per 60 s, plan 6.1), then send what is waiting.
  Future<void> appResumed() async {
    try {
      await _connection.checkConnection();
    } catch (e) {
      // Called without anyone waiting for it: nothing may escape.
      _log.log(LogEvent.uiError, error: e);
    }
    await syncNow();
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
      unawaited(syncNow(fromTimer: true));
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
