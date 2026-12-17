import 'package:flutter/foundation.dart';

import '../../domain/lock_grace.dart';
import 'settings_repository.dart';

/// The user's own display and security choices (plan 5.4, M9). They live in the
/// `settings` table, so they are inside the encrypted database and stay on this
/// phone. Nothing here is ever sent to the server.
class PreferencesRepository extends ChangeNotifier {
  PreferencesRepository(this._settings);

  final SettingsRepository _settings;

  /// `on` when the app lock is switched on; no row when it is off.
  static const String appLockKey = 'app_lock';

  /// Seconds the app may stay in the background before the lock asks again
  /// (issue #16); no row means "ask every time". Only meaningful while the lock
  /// is on.
  static const String appLockGraceKey = 'app_lock_grace';

  /// An `intl` locale name such as `en` or `de` that overrides the family's
  /// locale for numbers; no row means "same as Sure".
  static const String numberFormatKey = 'number_format';

  /// `on` when the monthly stats count every account added to the app; no row
  /// means only the accounts on the home screen (issue #106).
  static const String statsAllAccountsKey = 'stats_all_accounts';

  /// Throws the same storage errors as the database does. The lock treats a
  /// failure as "locked" (see `LockController`).
  Future<bool> appLockEnabled() async =>
      await _settings.get(appLockKey) == 'on';

  Future<void> setAppLockEnabled(bool enabled) async {
    await _settings.set(appLockKey, enabled ? 'on' : null);
    notifyListeners();
  }

  /// Unknown or damaged values count as [LockGrace.everyOpen] (the strictest).
  Future<LockGrace> appLockGrace() async =>
      LockGrace.fromStored(await _settings.get(appLockGraceKey));

  Future<void> setAppLockGrace(LockGrace grace) async {
    await _settings.set(appLockGraceKey, grace.stored);
    notifyListeners();
  }

  /// The chosen number-format locale, or null for "same as Sure".
  Future<String?> numberFormat() async {
    final value = await _settings.get(numberFormatKey);
    return (value == null || value.isEmpty) ? null : value;
  }

  Future<void> setNumberFormat(String? locale) async {
    await _settings.set(numberFormatKey, locale);
    notifyListeners();
  }

  /// The monthly stats' Home | All choice: true for all accounts.
  Future<bool> statsAllAccounts() async =>
      await _settings.get(statsAllAccountsKey) == 'on';

  Future<void> setStatsAllAccounts(bool all) async {
    await _settings.set(statsAllAccountsKey, all ? 'on' : null);
    notifyListeners();
  }
}
