import 'package:flutter/foundation.dart';

import '../data/repo/preferences_repository.dart';
import '../security/app_authenticator.dart';
import '../security/safe_logger.dart';
import '../security/screen_privacy.dart';

/// Where the app lock stands.
enum LockPhase {
  /// The setting has not been read yet. The app shows a blank screen (never
  /// the content), so nothing is visible before we know whether to lock.
  loading,

  /// Content is visible: the lock is off, or the user just proved who they are.
  unlocked,

  /// Content is hidden behind the lock screen.
  locked,
}

/// What happened when the user tried to switch the lock on.
enum LockEnableResult {
  enabled,

  /// The phone has no screen lock (PIN, pattern, password or biometrics) to
  /// ask for. Set one in Android first.
  unsupported,

  /// The user cancelled or the check failed. The lock stays off.
  failed,
}

/// The app lock (plan 10, Q14): off, or "on every open".
///
/// - The app locks on a cold start and every time it goes to the background
///   (so also on the way back from the calculator).
/// - While it is locked, no screen is visible (the lock screen covers the
///   whole app, including pushed screens and dialogs).
/// - While the lock is **on**, the window is marked secure, so Android's
///   recent-apps card is blank (and screenshots are blocked).
///
/// Three rules keep it safe and keep the owner from locking themself out:
/// 1. **Fail closed:** an error while reading the setting, or while asking the
///    phone, leaves the app locked; it never opens on an error.
/// 2. **Prove it before switching on:** the lock can only be turned on after
///    one successful unlock, so a phone whose prompt does not work cannot lock
///    its owner out.
/// 3. **No screen lock, no lock:** if the phone has no screen lock at all, the
///    prompt cannot be shown and the lock could never be opened. Anyone holding
///    such a phone can open everything anyway, so the app opens (and says so).
class LockController extends ChangeNotifier {
  LockController(
    this._preferences,
    this._authenticator,
    this._privacy, {
    SafeLogger? logger,
  }) : _log = logger ?? SafeLogger.instance;

  final PreferencesRepository _preferences;
  final AppAuthenticator _authenticator;
  final ScreenPrivacy _privacy;
  final SafeLogger _log;

  /// The text under the system prompt's title. The lock screen widget sets it
  /// to the translated text.
  String localizedReason = 'Unlock Sure Companion';

  LockPhase _phase = LockPhase.loading;
  bool _enabled = false;
  bool _busy = false;
  bool _loadFailed = false;
  bool _lastTryFailed = false;
  bool _noScreenLock = false;
  bool _disposed = false;

  LockPhase get phase => _phase;

  /// Is the lock switched on in the settings?
  bool get enabled => _enabled;

  /// The system prompt is on screen (or being asked for).
  bool get busy => _busy;

  /// The setting could not be read; the app stays locked until it can.
  bool get loadFailed => _loadFailed;

  /// The last try to unlock did not succeed (cancelled, wrong, stopped).
  bool get lastTryFailed => _lastTryFailed;

  /// The phone has no screen lock, so the app was opened without asking.
  /// Settings explains it.
  bool get noScreenLock => _noScreenLock;

  /// Reads the setting. At a cold start, a switched-on lock asks at once.
  Future<void> load() async {
    try {
      _enabled = await _preferences.appLockEnabled();
      _loadFailed = false;
    } catch (_) {
      // The database or the secure storage could not be read. We cannot know
      // whether the lock is on, so stay closed and let the user try again.
      _log.log(LogEvent.lockSettingUnreadable);
      _loadFailed = true;
      _phase = LockPhase.locked;
      _notify();
      return;
    }
    await _privacy.setSecure(_enabled);
    if (_enabled) {
      _phase = LockPhase.locked;
      _log.log(LogEvent.appLocked);
      _notify();
      await unlock();
    } else {
      _phase = LockPhase.unlocked;
      _notify();
    }
  }

  /// Shows the system prompt. Does nothing unless the app is locked.
  Future<void> unlock() async {
    if (_busy) return;
    if (_loadFailed) return load();
    if (_phase != LockPhase.locked) return;
    _busy = true;
    _lastTryFailed = false;
    _notify();
    var outcome = AuthOutcome.failed;
    try {
      if (await _authenticator.isSupported()) {
        outcome = await _authenticator.authenticate(localizedReason);
      } else {
        outcome = AuthOutcome.unavailable;
      }
    } catch (_) {
      outcome = AuthOutcome.failed;
    }
    _busy = false;
    switch (outcome) {
      case AuthOutcome.success:
        _phase = LockPhase.unlocked;
        _noScreenLock = false;
        _log.log(LogEvent.appUnlocked);
      case AuthOutcome.unavailable:
        // Rule 3 in the class comment.
        _phase = LockPhase.unlocked;
        _noScreenLock = true;
        _log.log(LogEvent.lockUnavailable);
      case AuthOutcome.failed:
        _lastTryFailed = true;
        _log.log(LogEvent.unlockFailed);
    }
    _notify();
  }

  /// The app went to the background: lock it. (Nothing is asked now; the
  /// prompt comes when the app is back.)
  void appPaused() {
    if (_enabled && _phase == LockPhase.unlocked && !_busy) {
      _phase = LockPhase.locked;
      _lastTryFailed = false;
      _log.log(LogEvent.appLocked);
      _notify();
    }
  }

  /// The app is back in front: ask, if it is locked.
  Future<void> appResumed() async {
    if (_phase == LockPhase.locked && !_busy) await unlock();
  }

  /// Switches the lock on, after one successful unlock (rule 2).
  Future<LockEnableResult> enable() async {
    if (_busy) return LockEnableResult.failed;
    _busy = true;
    _notify();
    var outcome = AuthOutcome.failed;
    try {
      if (await _authenticator.isSupported()) {
        outcome = await _authenticator.authenticate(localizedReason);
      } else {
        outcome = AuthOutcome.unavailable;
      }
    } catch (_) {
      outcome = AuthOutcome.failed;
    }
    _busy = false;
    if (outcome != AuthOutcome.success) {
      _notify();
      return outcome == AuthOutcome.unavailable
          ? LockEnableResult.unsupported
          : LockEnableResult.failed;
    }
    await _preferences.setAppLockEnabled(true);
    await _privacy.setSecure(true);
    _enabled = true;
    _noScreenLock = false;
    _log.log(LogEvent.lockEnabled);
    _notify();
    return LockEnableResult.enabled;
  }

  /// Switches the lock off. The app is open when this is called (the user is
  /// in the settings), so no extra check is asked.
  Future<void> disable() async {
    await _preferences.setAppLockEnabled(false);
    await _privacy.setSecure(false);
    _enabled = false;
    _log.log(LogEvent.lockDisabled);
    _notify();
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
