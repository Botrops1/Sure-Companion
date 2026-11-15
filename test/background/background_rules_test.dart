// Guards for the background check (issue #17): where the plugin code may live,
// what the notification may say, and that the Android side matches the Dart side.
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/background/alert_notifier.dart';
import 'package:sure_companion/domain/background_alert.dart';
import 'package:sure_companion/l10n/app_localizations.dart';

Iterable<File> dartFilesIn(String dir) =>
    Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

void main() {
  test(
    'only lib/background/ imports the background and notification packages',
    () {
      final offenders = <String>[];
      for (final file in dartFilesIn('lib')) {
        final path = file.path.replaceAll('\\', '/');
        if (path.startsWith('lib/background/')) continue;
        final text = file.readAsStringSync();
        if (text.contains('package:workmanager/') ||
            text.contains('package:flutter_local_notifications/')) {
          offenders.add(path);
        }
      }
      expect(offenders, isEmpty);
    },
  );

  group('the notification text', () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    test('depends only on the reason and holds no amount, name or address', () {
      for (final reason in BackgroundAlertReason.values) {
        final text = alertText(l10n, reason);
        expect(text, isNotEmpty, reason: '$reason');
        // No digits (amounts, counts, dates), no currency, no placeholders.
        expect(
          text,
          isNot(matches(RegExp(r'[0-9€\$£{}@/]'))),
          reason: '$reason',
        );
      }
      expect(l10n.backgroundAlertTitle, 'Sure Companion');
    });

    test('every reason has its own text', () {
      final texts = {
        for (final r in BackgroundAlertReason.values) alertText(l10n, r),
      };
      expect(texts, hasLength(BackgroundAlertReason.values.length));
    });

    test('the ARB entries for the notification have no placeholders', () {
      final arb = File('lib/l10n/app_en.arb').readAsStringSync();
      final lines = arb
          .split('\n')
          .where((l) => l.contains('"backgroundAlert'));
      expect(lines, isNotEmpty);
      for (final line in lines) {
        expect(line.contains(RegExp(r'\{[a-zA-Z]')), isFalse, reason: line);
      }
    });
  });

  test('the rules: a check every few hours, at most a reminder a day', () {
    // WorkManager cannot run more often than every 15 minutes.
    expect(
      BackgroundRules.checkEvery,
      greaterThanOrEqualTo(const Duration(minutes: 15)),
    );
    expect(
      BackgroundRules.checkEvery,
      lessThanOrEqualTo(const Duration(hours: 6)),
    );
    expect(BackgroundRules.waitingLimit, const Duration(hours: 24));
    expect(
      BackgroundRules.reminderEvery,
      greaterThanOrEqualTo(const Duration(hours: 24)),
    );
  });

  group('the Android side matches the Dart side', () {
    test(
      'the notification icon exists and is kept by the resource shrinker',
      () {
        final dart = File('lib/background/alert_notifier.dart')
            .readAsStringSync();
        expect(RegExp("'ic_stat_check'").allMatches(dart), hasLength(2));
        expect(
          File('android/app/src/main/res/drawable/ic_stat_check.xml')
              .existsSync(),
          isTrue,
        );
        expect(
          File('android/app/src/main/res/raw/keep.xml').readAsStringSync(),
          contains('@drawable/ic_stat_check'),
        );
      },
    );

    test(
      'Java library desugaring is on (the notification plugin needs it)',
      () {
        final gradle = File('android/app/build.gradle.kts').readAsStringSync();
        expect(gradle, contains('isCoreLibraryDesugaringEnabled = true'));
        expect(gradle, contains('coreLibraryDesugaring('));
      },
    );

    test(
      'the background function can be found by Android in a release build',
      () {
        final entry = File('lib/background/background_entry.dart')
            .readAsStringSync();
        expect(
          entry,
          contains("@pragma('vm:entry-point')\nvoid backgroundDispatcher()"),
        );
        expect(
          File('lib/background/background_scheduler.dart').readAsStringSync(),
          contains('initialize(backgroundDispatcher)'),
        );
      },
    );

    test('the repeating job has a stable name and survives updates', () {
      final scheduler = File('lib/background/background_scheduler.dart')
          .readAsStringSync();
      expect(scheduler, contains('ExistingPeriodicWorkPolicy.update'));
      // No network constraint: with no network the check still warns about
      // entries that waited more than a day.
      expect(scheduler, contains('NetworkType.notRequired'));
    });
  });

  test('the background run never creates or resets the database', () {
    final entry = File('lib/background/background_entry.dart')
        .readAsStringSync();
    // It must look at the key first: opening without one would delete the file.
    final guard = entry.indexOf('isValidDatabaseKey');
    final open = entry.indexOf('DatabaseHolder.encrypted');
    expect(guard, greaterThan(-1));
    expect(open, greaterThan(guard));
  });
}
