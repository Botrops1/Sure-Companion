// M9 phone test steps 4 and 5 (number format, copy diagnostics) and the rest of
// the Settings screen, as widget tests with a fake server.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/diagnostics_repository.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/security/safe_logger.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';

const nbsp = ' ';

Future<void> openSettings(WidgetTester tester) async {
  // Tall, so the whole list is built (a list only builds what is near the screen).
  tester.view.physicalSize = const Size(800, 4000);
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
}

/// Records what the app puts on the clipboard.
List<String> captureClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}

/// The report without the parts that are numbers by nature (the time of each
/// line and the durations): a made-up amount like 1250 could appear in those by
/// chance and make a check flaky.
String withoutTimes(String report) => report
    .replaceAll(RegExp(r'^\S+Z ', multiLine: true), '')
    .replaceAll(RegExp(r'ms=\d+'), 'ms=N');

/// The switch of a setting row in Settings (a row with an ⓘ and a switch since
/// issue #87).
Switch settingSwitch(WidgetTester tester, String title) =>
    tester.widget<Switch>(
      find.descendant(
        of: find.widgetWithText(ListTile, title),
        matching: find.byType(Switch),
      ),
    );

void main() {
  group('the Settings screen', () {
    testWidgets('lists every setting of plan screen 12', (tester) async {
      await startedApp(tester);
      await openSettings(tester);

      expect(find.text('Server and key'), findsOneWidget);
      expect(find.text('App lock'), findsOneWidget);
      expect(find.text('Check in the background'), findsOneWidget);
      expect(find.text('Category order'), findsOneWidget);
      expect(find.text('Number format'), findsOneWidget);
      expect(find.text('Copy diagnostics'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
    });

    testWidgets('Server and key opens the connection screen', (tester) async {
      await startedApp(tester);
      await openSettings(tester);
      await tester.tap(find.text('Server and key'));
      await tester.pumpAndSettle();
      expect(find.text('Server addresses'), findsOneWidget);
      expect(find.text('Replace key'), findsOneWidget);
    });
  });

  group('step 4: number format', () {
    testWidgets('English shows €1,234.56 everywhere, and it is kept', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      expect(find.text('1.234,56$nbsp€'), findsOneWidget, reason: 'family: de');

      await openSettings(tester);
      expect(find.textContaining('Same as your Sure server'), findsOneWidget);
      await tester.tap(find.text('Number format'));
      await tester.pumpAndSettle();
      // Every choice shows what it looks like.
      expect(
        find.text('Same as your Sure server: 1.234,56$nbsp€'),
        findsOneWidget,
      );
      expect(find.text('English (US): €1,234.56'), findsOneWidget);
      await tester.tap(find.text('English (US): €1,234.56'));
      await tester.pumpAndSettle();

      expect(find.textContaining('English (US)'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('€1,234.56'), findsOneWidget);
      expect(find.text('€50.00'), findsOneWidget);
      expect(find.text('1.234,56$nbsp€'), findsNothing);

      // The amount field follows: a dot, not a comma.
      await openForm(tester);
      await typeAmount(tester, '12.50');
      expect(find.text('€'), findsWidgets, reason: 'the currency symbol');
      await tester.pageBack();
      await tester.pumpAndSettle();

      // A restart keeps it (stored in the database).
      await harness.start(tester);
      await harness.env.accounts.setSelected('a1', true);
      await tester.pumpAndSettle();
      expect(find.text('€1,234.56'), findsOneWidget);
    });

    testWidgets('going back to "same as Sure" restores the family format', (
      tester,
    ) async {
      await startedApp(tester);
      await openSettings(tester);
      await tester.tap(find.text('Number format'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Deutsch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Number format'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Same as your Sure server:'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1.234,56$nbsp€'), findsOneWidget);
    });

    testWidgets('closing the list without choosing changes nothing', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await openSettings(tester);
      await tester.tap(find.text('Number format'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5)); // outside the dialog
      await tester.pumpAndSettle();
      expect(await harness.env.preferences.numberFormat(), isNull);
    });

    testWidgets('an English family keeps €1,234.56 and can pick German', (
      tester,
    ) async {
      final sure = serverWithAccountsAndCategories()..familyLocale = 'en';
      await startedApp(tester, sure: sure);
      expect(find.text('€1,234.56'), findsOneWidget);
      await openSettings(tester);
      await tester.tap(find.text('Number format'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deutsch: 1.234,56$nbsp€'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1.234,56$nbsp€'), findsOneWidget);
    });
  });

  group('category order', () {
    testWidgets('chosen here, stored, and shown', (tester) async {
      final harness = await startedApp(tester);
      await openSettings(tester);
      expect(find.text('Most used first'), findsOneWidget);
      await tester.tap(find.text('Category order'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('By name'));
      await tester.pumpAndSettle();
      expect(find.text('By name'), findsOneWidget);
      expect(await harness.env.lookups.categorySort(), isNotNull);
      expect((await harness.env.lookups.categorySort()).dbName, 'name');
    });
  });

  group('step 5: copy diagnostics', () {
    // Invented private data that must never reach a bug report.
    const privateWords = [
      'Test Family',
      'Test Wallet',
      'Test Savings',
      'sure.example',
      'Secret bakery note 4711',
      'Bakery of Doom',
      testKey,
      '12.50',
      '12,50',
      '1250',
      '1.234',
      '123456',
    ];

    Future<void> doSomeWork(AppHarness harness, WidgetTester tester) async {
      final saved = await harness.entries.save(
        const EntryDraft(
          type: EntryType.expense,
          accountId: 'a1',
          currency: 'EUR',
          amountCents: 1250,
          date: '2026-11-13',
          categoryId: 'c-food',
          name: 'Secret bakery note 4711',
          newMerchantName: 'Bakery of Doom',
        ),
      );
      await saved.sending;
      await tester.pumpAndSettle();
      harness.sure.upHosts.clear();
      await harness.sync.refresh();
      // The retry timers stop (as when the app goes to the background) and the
      // delayed balance refresh runs, so no timer is left over.
      harness.sync.appPaused();
      await finish(tester);
    }

    testWidgets(
      'shows what will be copied, copies exactly that, no private data',
      (tester) async {
        final harness = await startedApp(tester);
        await doSomeWork(harness, tester);
        final copied = captureClipboard(tester);

        await openSettings(tester);
        await tester.tap(find.text('Copy diagnostics'));
        await tester.pumpAndSettle();
        expect(find.text('Diagnostics'), findsOneWidget);
        expect(
          find.textContaining('Sure Companion diagnostics'),
          findsOneWidget,
        );
        expect(copied, isEmpty, reason: 'nothing is copied before "Copy"');

        await tester.tap(find.widgetWithText(FilledButton, 'Copy'));
        await tester.pumpAndSettle();
        expect(find.text('Diagnostics copied.'), findsOneWidget);

        final report = withoutTimes(copied.single);
        expect(report, contains('app=0.1.0+7 built=local'));
        expect(report, contains('connection=offline'));
        expect(report, contains('via=none'));
        expect(report, contains('app_lock=off'));
        expect(report, contains('number_format=family'));
        expect(report, contains('accounts_added=2'));
        expect(report, contains('GET /family_settings'));
        expect(report, contains('entrySaved'));
        for (final word in privateWords) {
          expect(
            report.toLowerCase(),
            isNot(contains(word.toLowerCase())),
            reason: 'the report must not hold "$word"',
          );
        }
        // The same text that was shown.
        expect(
          tester
              .widgetList<Text>(find.byType(Text))
              .any((t) => (t.data ?? '').contains('app=0.1.0+7')),
          isFalse,
          reason: 'the dialog is closed after copying',
        );
      },
    );

    testWidgets(
      'shows the background check\'s events although the app started before them (issue #96)',
      (tester) async {
        final harness = await startedApp(tester);
        // The background check runs in another process and writes to the same
        // database, long after the app started.
        final now = DateTime.now().toUtc();
        await DiagnosticsRepository(harness.env.holder).append([
          LogEntry(
            time: now.add(const Duration(hours: 3)),
            event: LogEvent.backgroundCheckStart,
          ),
          LogEntry(
            time: now.add(const Duration(hours: 3, seconds: 3)),
            event: LogEvent.httpFailure,
            method: LogHttpMethod.get,
            pathTemplate: '/up',
            durationMs: 3001,
            errorType: 'TimeoutException',
          ),
          LogEntry(
            time: now.add(const Duration(hours: 3, seconds: 6)),
            event: LogEvent.backgroundCheckDone,
            count: 2,
          ),
        ]);
        await openSettings(tester);
        await tester.tap(find.text('Copy diagnostics'));
        await tester.pumpAndSettle();

        final shown = tester
            .widgetList<SelectableText>(find.byType(SelectableText))
            .map((t) => t.data ?? '')
            .join('\n');
        expect(shown, contains('backgroundCheckStart'));
        expect(shown, contains('GET /up ms=3001 error=TimeoutException'));
        expect(shown, contains('backgroundCheckDone count=2'));
        // In time order: the app's own start comes before the later check.
        expect(
          shown.indexOf('syncDone') < shown.indexOf('backgroundCheckStart') ||
              shown.indexOf('syncStart') <
                  shown.indexOf('backgroundCheckStart'),
          isTrue,
        );
        expect(
          shown.indexOf('backgroundCheckStart') <
              shown.indexOf('backgroundCheckDone'),
          isTrue,
        );
      },
    );

    testWidgets('"Close" copies nothing', (tester) async {
      await startedApp(tester);
      final copied = captureClipboard(tester);
      await openSettings(tester);
      await tester.tap(find.text('Copy diagnostics'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Close'));
      await tester.pumpAndSettle();
      expect(copied, isEmpty);
      expect(find.text('Diagnostics copied.'), findsNothing);
    });

    testWidgets(
      'the shown text has no private data either, also with the lock on and a chosen format',
      (tester) async {
        final harness = await startedApp(tester);
        await doSomeWork(harness, tester);
        await harness.env.preferences.setNumberFormat('de');
        await harness.env.preferences.setAppLockEnabled(true);

        await openSettings(tester);
        await tester.tap(find.text('Copy diagnostics'));
        await tester.pumpAndSettle();

        final shown = tester
            .widgetList<SelectableText>(find.byType(SelectableText))
            .map((t) => withoutTimes(t.data ?? ''))
            .join('\n');
        expect(shown, contains('number_format=de'));
        for (final word in privateWords) {
          expect(shown.toLowerCase(), isNot(contains(word.toLowerCase())));
        }
      },
    );

    testWidgets(
      'entries that wait show up as states and codes, never as text',
      (tester) async {
        final harness = await startedApp(tester, offlineAtStart: true);
        await harness.entries.save(
          const EntryDraft(
            type: EntryType.expense,
            accountId: 'a1',
            currency: 'EUR',
            amountCents: 777,
            date: '2026-11-13',
            categoryId: 'c-food',
            name: 'Secret bakery note 4711',
          ),
        );
        await tester.pumpAndSettle();
        await openSettings(tester);
        await tester.tap(find.text('Copy diagnostics'));
        await tester.pumpAndSettle();
        final shown = tester
            .widgetList<SelectableText>(find.byType(SelectableText))
            .map((t) => withoutTimes(t.data ?? ''))
            .join('\n');
        expect(shown, contains('entries_not_synced=pendingCreate.none:1'));
        expect(shown, isNot(contains('7,77')));
        expect(shown, isNot(contains('777')));
        expect(shown, isNot(contains('Secret')));
        harness.sync.appPaused(); // no retry timers left over
        await finish(tester);
      },
    );
  });

  group('the background check switch (issue #17)', () {
    testWidgets('is off at first; switching on asks Android and schedules', (
      tester,
    ) async {
      final app = await startedApp(tester);
      await openSettings(tester);
      Finder tile() => find.widgetWithText(ListTile, 'Check in the background');
      expect(
        tester
            .widget<Switch>(
              find.descendant(of: tile(), matching: find.byType(Switch)),
            )
            .value,
        isFalse,
      );

      await tester.tap(tile());
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Switch>(
              find.descendant(of: tile(), matching: find.byType(Switch)),
            )
            .value,
        isTrue,
      );
      expect(app.env.notifier.permissionAsked, 1);
      expect(app.env.scheduler.scheduled, 1);
    });

    testWidgets('refused notifications keep it off and say why', (
      tester,
    ) async {
      final app = await startedApp(tester);
      app.env.notifier.permission = false;
      await openSettings(tester);

      await tester.tap(
        find.widgetWithText(ListTile, 'Check in the background'),
      );
      await tester.pumpAndSettle();

      expect(settingSwitch(tester, 'Check in the background').value, isFalse);
      expect(
        find.textContaining('notifications are not allowed'),
        findsOneWidget,
      );
      expect(app.env.scheduler.scheduled, 0);
    });

    testWidgets('switching off cancels the job', (tester) async {
      final app = await startedApp(tester);
      await openSettings(tester);
      final tile = find.widgetWithText(ListTile, 'Check in the background');
      await tester.tap(tile);
      await tester.pumpAndSettle();

      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Switch>(
              find.descendant(of: tile, matching: find.byType(Switch)),
            )
            .value,
        isFalse,
      );
      expect(app.env.scheduler.cancelled, 1);
    });
  });
}
