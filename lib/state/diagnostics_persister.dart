import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/repo/diagnostics_repository.dart';
import '../security/safe_logger.dart';

/// Saves the safe logger's events to the database in batches (issue #22), so
/// "Copy diagnostics" still has them after Android killed the app.
///
/// - Never on every log line: a write is scheduled [delay] after the first new
///   event, and one more happens when the app goes to the background (Android
///   may kill it there).
/// - Never blocks the UI: everything is asynchronous and fire-and-forget.
/// - Failing to save never logs anything (that would feed itself); the events
///   are put back and tried again at the next write.
class DiagnosticsPersister with WidgetsBindingObserver {
  DiagnosticsPersister(
    this._logger,
    this._repo, {
    this.delay = const Duration(seconds: 5),
  });

  final SafeLogger _logger;
  final DiagnosticsRepository _repo;
  final Duration delay;
  Timer? _timer;
  Future<void>? _writeRunning;
  bool _started = false;

  /// Loads the events of earlier runs into the logger, then starts saving.
  /// Safe to call once; failures are swallowed (the log just stays in memory).
  Future<void> start() async {
    if (_started) return;
    _started = true;
    _logger.onEntry = _schedule;
    WidgetsBinding.instance.addObserver(this);
    try {
      _logger.restore(await _repo.load());
    } catch (_) {
      // The database could not be read (for example it was reset). Not fatal.
    }
    if (_logger.entries.isNotEmpty) _schedule();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    if (_logger.onEntry == _schedule) _logger.onEntry = null;
    if (_started) WidgetsBinding.instance.removeObserver(this);
    _started = false;
  }

  void _schedule() {
    _timer ??= Timer(delay, () {
      _timer = null;
      unawaited(flush());
    });
  }

  /// Writes what is waiting. Public for tests and for the lifecycle hook. A
  /// write that is already running is waited for instead of started twice.
  Future<void> flush() {
    final running = _writeRunning;
    if (running != null) return running;
    final batch = _logger.takeUnsaved();
    if (batch.isEmpty) return Future.value();
    return _writeRunning = _write(batch);
  }

  Future<void> _write(List<LogEntry> batch) async {
    try {
      await _repo.append(batch);
    } catch (_) {
      _logger.requeue(batch);
    } finally {
      _writeRunning = null;
    }
  }

  /// Makes the logger's list match the database (issue #96): writes what is
  /// waiting, then reads everything back. The background check saves its events
  /// from another process, so without this "Copy diagnostics" would not show
  /// them until the app was restarted. A failure leaves the list as it was.
  Future<void> refresh() async {
    try {
      await _writeRunning;
      await flush();
      _logger.reloadFrom(await _repo.load());
    } catch (_) {
      // The database could not be read. The in-memory list is still shown.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _timer?.cancel();
      _timer = null;
      unawaited(flush());
    }
  }
}
