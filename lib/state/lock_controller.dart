import 'package:flutter/foundation.dart';

import '../data/repo/preferences_repository.dart';
import '../domain/lock_grace.dart';
import '../security/app_authenticator.dart';
import '../security/boot_clock.dart';
import '../security/safe_logger.dart';
import '../security/screen_privacy.dart';

/// Where the app lock stands.
enum LockPhase {
  /// The setting has not been read yet. The app shows a blank screen (never
  /// the content), so nothing is visible before we know whether to lock.
  loading,

  /// The app just came back from the background while a grace period is on,
  /// and the app is deciding (a few milliseconds) whether the grace period is
  /// over. The content stays hidden, as blank as `loading`.
  checking,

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

/// The app lock (plan 10, Q14): off, or on. When on, it asks on every open, or
/// (issue #16) only after the app was away for longer than the chosen grace
/// period.
///
/// - The app always asks on a cold start.
/// - Back from the background it asks every time ([LockGrace.everyOpen], the
///   default), or only when the app was away for the grace period or longer.
///   The time away is measured with [BootClock] (not the wall clock, so
///   changing the phone's time does not unlock) and kept only in memory. If
///   the clock cannot be read, the lock asks.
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
    this._clock,
    SafeLogger? logger,
  }) : _log = logger ?? SafeLogger.instance;

  final PreferencesRepository _preferences;
  final AppAuthenticator _authenticator;
  final ScreenPrivacy _privacy;

  /// Without a clock the grace period never applies (the lock asks every time).
  final BootClock? _clock;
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
  LockGrace _grace = LockGrace.everyOpen;

  /// When the app went to the background, while a grace period is running.
  /// Null: the app is in front, or nothing is being timed.
  Future<Duration?>? _leftAt;

  /// Bumped whenever a pending grace check must give up (the app left again).
  int _checkId = 0;

  LockPhase get phase => _phase;

  /// Is the lock switched on in the settings?
  bool get enabled => _enabled;

  /// How long the app may be away before the lock asks again.
  LockGrace get grace => _grace;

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
      _grace = await _preferences.appLockGrace();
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
    _leftAt = null;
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

  /// The app went to the background. With the grace period off, lock it now
  /// (nothing is asked until the app is back). With a grace period, note the
  /// time and keep the app open: the window is already secure (blank
  /// recent-apps card), and [appResumed] decides.
  void appPaused() {
    if (!_enabled || _busy) return;
    if (_phase == LockPhase.checking) {
      // The app left again before the check finished: give up the check and
      // lock, so the next return asks.
      _checkId++;
      _lockNow();
      return;
    }
    if (_phase != LockPhase.unlocked) return;
    if (_grace == LockGrace.everyOpen || _clock == null) {
      _lockNow();
      return;
    }
    // Keep the first time if a second "paused" arrives without a resume.
    _leftAt ??= _readClock();
  }

  /// The app is back in front: ask if it is locked, or if the grace period is
  /// over.
  Future<void> appResumed() async {
    final left = _leftAt;
    if (left != null && _phase == LockPhase.unlocked) {
      _leftAt = null;
      await _checkGrace(left);
      return;
    }
    if (_phase == LockPhase.locked && !_busy) await unlock();
  }

  Future<Duration?> _readClock() async {
    try {
      return await _clock?.elapsed();
    } catch (_) {
      return null;
    }
  }

  void _lockNow() {
    _phase = LockPhase.locked;
    _lastTryFailed = false;
    _leftAt = null;
    _log.log(LogEvent.appLocked);
    _notify();
  }

  /// Hides the app first, then decides. Everything unclear means "ask":
  /// a clock that cannot be read, or one that went backwards.
  Future<void> _checkGrace(Future<Duration?> left) async {
    final id = ++_checkId;
    _phase = LockPhase.checking;
    _notify();
    final then = await left;
    final now = await _readClock();
    if (id != _checkId) return; // the app left again; appPaused locked it
    final away = (then == null || now == null) ? null : now - then;
    if (away != null && !away.isNegative && away < _grace.duration) {
      _phase = LockPhase.unlocked;
      _notify();
      return;
    }
    _lockNow();
    await unlock();
  }

  /// Chooses how long the app may be away before it asks again. The app is
  /// open when this is called (the user is in the settings).
  Future<void> setGrace(LockGrace grace) async {
    await _preferences.setAppLockGrace(grace);
    _grace = grace;
    _leftAt = null;
    _log.log(LogEvent.lockGraceChanged);
    _notify();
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
    _leftAt = null;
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
