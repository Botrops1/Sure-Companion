import 'package:flutter/foundation.dart';

import '../background/alert_notifier.dart';
import '../background/background_scheduler.dart';
import '../data/repo/background_repository.dart';
import '../security/safe_logger.dart';

/// How switching the background check on ended.
enum BackgroundEnableResult {
  enabled,

  /// The user did not allow notifications. The switch stays off.
  permissionDenied,

  /// The check could not be set up. The switch stays off.
  failed,
}

/// The user's switch for the background check (issue #17, Settings screen) and
/// the link between the switch, Android's scheduler and the notification.
///
/// Off by default. Switching on asks for the notification permission first: a
/// check that cannot warn would only cost battery.
class BackgroundController extends ChangeNotifier {
  BackgroundController(
    this._settings,
    this._scheduler,
    this._notifier, {
    SafeLogger? logger,
  }) : _log = logger ?? SafeLogger.instance;

  final BackgroundRepository _settings;
  final BackgroundScheduler _scheduler;
  final AlertNotifier _notifier;
  final SafeLogger _log;

  bool _enabled = false;
  bool _busy = false;
  bool _disposed = false;

  bool get enabled => _enabled;

  /// Switching is going on (the permission dialog may be on screen).
  bool get busy => _busy;

  /// App start: reads the switch, and (when it is on) asks Android again to run
  /// the check, which also repairs it after an update. Never throws.
  Future<void> load() async {
    try {
      _enabled = await _settings.enabled();
      if (_enabled) await _scheduler.schedule();
    } catch (e, s) {
      _log.log(LogEvent.uiError, error: e, stack: s);
    }
    _notify();
  }

  Future<BackgroundEnableResult> enable() async {
    if (_busy) return BackgroundEnableResult.failed;
    _busy = true;
    _notify();
    try {
      if (!await _notifier.requestPermission()) {
        _log.log(LogEvent.notificationPermissionDenied);
        return BackgroundEnableResult.permissionDenied;
      }
      await _settings.setEnabled(true);
      try {
        await _scheduler.schedule();
      } catch (e) {
        // Do not leave a switch on that does nothing.
        await _settings.setEnabled(false);
        rethrow;
      }
      _enabled = true;
      _log.log(LogEvent.backgroundEnabled);
      return BackgroundEnableResult.enabled;
    } catch (e, s) {
      _log.log(LogEvent.uiError, error: e, stack: s);
      return BackgroundEnableResult.failed;
    } finally {
      _busy = false;
      _notify();
    }
  }

  /// Returns false when it could not be switched off completely.
  Future<bool> disable() async {
    if (_busy) return false;
    _busy = true;
    _notify();
    try {
      await _settings.setEnabled(false);
      _enabled = false;
      _log.log(LogEvent.backgroundDisabled);
      await _scheduler.cancel();
      await _notifier.clear();
      return true;
    } catch (e, s) {
      _log.log(LogEvent.uiError, error: e, stack: s);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  /// The app came to the front: the user is looking, so a warning that is still
  /// in the notification shade goes away. It is not forgotten: the same warning
  /// is not shown again for a day (see `decideAlert`). Never throws.
  Future<void> appResumed() async {
    if (!_enabled) return;
    try {
      await _notifier.clear();
    } catch (e, s) {
      _log.log(LogEvent.uiError, error: e, stack: s);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
