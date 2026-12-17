import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/preferences_repository.dart';
import 'package:sure_companion/data/repo/settings_repository.dart';

import '../support/test_database.dart';

void main() {
  late PreferencesRepository preferences;
  late SettingsRepository settings;

  setUp(() {
    settings = SettingsRepository(memoryHolder());
    preferences = PreferencesRepository(settings);
  });

  test('defaults: lock off, number format "same as Sure"', () async {
    expect(await preferences.appLockEnabled(), isFalse);
    expect(await preferences.numberFormat(), isNull);
  });

  test(
    'the lock is stored as a setting and can be switched off again',
    () async {
      await preferences.setAppLockEnabled(true);
      expect(await settings.get('app_lock'), 'on');
      expect(await preferences.appLockEnabled(), isTrue);

      await preferences.setAppLockEnabled(false);
      expect(await settings.get('app_lock'), isNull, reason: 'row removed');
      expect(await preferences.appLockEnabled(), isFalse);
    },
  );

  test('anything but "on" counts as off', () async {
    await settings.set('app_lock', 'yes please');
    expect(await preferences.appLockEnabled(), isFalse);
  });

  test('monthly stats Home | All (issue #106): Home by default, All is '
      'stored, Home removes the row', () async {
    expect(await preferences.statsAllAccounts(), isFalse);
    await preferences.setStatsAllAccounts(true);
    expect(await settings.get('stats_all_accounts'), 'on');
    expect(await preferences.statsAllAccounts(), isTrue);
    await preferences.setStatsAllAccounts(false);
    expect(await settings.get('stats_all_accounts'), isNull);
    expect(await preferences.statsAllAccounts(), isFalse);
  });

  test('number format: stored, read, and cleared', () async {
    await preferences.setNumberFormat('en');
    expect(await settings.get('number_format'), 'en');
    expect(await preferences.numberFormat(), 'en');

    await preferences.setNumberFormat(null);
    expect(await preferences.numberFormat(), isNull);
  });

  test('an empty stored format counts as none', () async {
    await settings.set('number_format', '');
    expect(await preferences.numberFormat(), isNull);
  });

  test('every change tells the listeners (screens follow at once)', () async {
    var told = 0;
    preferences.addListener(() => told++);
    await preferences.setAppLockEnabled(true);
    await preferences.setNumberFormat('de');
    expect(told, 2);
  });
}
