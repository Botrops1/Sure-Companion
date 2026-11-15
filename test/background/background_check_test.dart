// The background check of issue #17 with a real (in-memory) database and fakes
// for the server, Android's scheduler and the notification shade.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/background/background_check.dart';
import 'package:sure_companion/data/repo/background_repository.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/data/repo/settings_repository.dart';
import 'package:sure_companion/domain/background_alert.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/security/safe_logger.dart';

import '../support/fake_background.dart';
import '../support/test_database.dart';

const draft = EntryDraft(
  type: EntryType.expense,
  accountId: 'a1',
  currency: 'EUR',
  amountCents: 1250,
  date: '2026-11-15',
  categoryId: 'c1',
  name: 'Test Bread',
);

class Fixture {
  Fixture() {
    entries = EntriesRepository(holder, clock: () => now);
    settings = BackgroundRepository(SettingsRepository(holder));
    check = BackgroundCheck(
      settings: settings,
      entries: entries,
      notifier: notifier,
      logger: log,
      clock: () => now,
      sendWaiting: () async {
        sends++;
        await onSend?.call();
        return result;
      },
    );
  }

  final holder = memoryHolder();
  final notifier = FakeNotifier();
  final log = SafeLogger();
  DateTime now = DateTime.utc(2026, 11, 15, 8);
  late final EntriesRepository entries;
  late final BackgroundRepository settings;
  late final BackgroundCheck check;

  /// How many times the check tried to send, and what it found.
  int sends = 0;
  SendAttemptResult result = const SendAttemptResult();

  /// What "sending" does in the test (for example: the server took the entry).
  Future<void> Function()? onSend;

  void later(Duration d) => now = now.add(d);
}

void main() {
  late Fixture f;
  setUp(() async {
    f = Fixture();
    await f.settings.setEnabled(true);
  });
  tearDown(() => f.holder.close());

  group('when it does nothing', () {
    test('the user did not switch it on', () async {
      await f.settings.setEnabled(false);
      await f.entries.createLocal(draft);
      f.later(const Duration(days: 3));

      expect(await f.check.run(), BackgroundOutcome.disabled);
      expect(f.sends, 0);
      expect(f.notifier.shown, isEmpty);
    });

    test('nothing waits: no request is made and nothing is shown', () async {
      expect(await f.check.run(), BackgroundOutcome.nothingToDo);
      expect(f.sends, 0);
      expect(f.notifier.shown, isEmpty);
    });

    test('entries that the server has are not waiting', () async {
      final e = await f.entries.createLocal(draft);
      await f.entries.removeLocal(e.localId);
      expect(await f.check.run(), BackgroundOutcome.nothingToDo);
      expect(f.sends, 0);
    });

    test('the app is sending right now: the queue is left alone', () async {
      final e = await f.entries.createLocal(draft);
      await f.entries.markInFlight(e.localId, 'a1');
      f.later(const Duration(seconds: 30));

      expect(await f.check.run(), BackgroundOutcome.appBusy);
      expect(f.sends, 0);
      expect(f.notifier.shown, isEmpty);
    });

    test(
      'an in-flight mark from a killed app is old: the check goes on',
      () async {
        final e = await f.entries.createLocal(draft);
        await f.entries.markInFlight(e.localId, 'a1');
        f.later(const Duration(minutes: 10));

        expect(await f.check.run(), BackgroundOutcome.checked);
        expect(f.sends, 1);
      },
    );
  });

  group('sending', () {
    test('sends what waits, and stays quiet when it all arrived', () async {
      final e = await f.entries.createLocal(draft);
      f.onSend = () => f.entries.removeLocal(e.localId);
      f.later(const Duration(days: 5)); // waited long, but it is sent now

      expect(await f.check.run(), BackgroundOutcome.nothingToDo);
      expect(f.sends, 1);
      expect(f.notifier.shown, isEmpty);
    });

    test(
      'needs attention only: nothing to send, but the user is told',
      () async {
        final e = await f.entries.createLocal(draft);
        await f.entries.markNeedsAttention(e.localId, 'category_gone');

        await f.check.run();

        expect(
          f.sends,
          0,
          reason: 'a problem entry is not sent again by itself',
        );
        expect(f.notifier.shown, [BackgroundAlertReason.needsAttention]);
      },
    );
  });

  group('no network (must not spam)', () {
    test('a short wait without network shows nothing', () async {
      await f.entries.createLocal(draft);
      f.later(const Duration(hours: 4));

      await f.check.run();

      expect(f.sends, 1);
      expect(f.notifier.shown, isEmpty);
    });

    test(
      'more than a day without network shows one warning, not one per check',
      () async {
        await f.entries.createLocal(draft);
        f.later(const Duration(hours: 25));
        await f.check.run();
        expect(f.notifier.shown, [BackgroundAlertReason.waitingLong]);

        // Android runs the check every few hours for the next day.
        for (var i = 0; i < 7; i++) {
          f.later(const Duration(hours: 3));
          await f.check.run();
        }
        expect(f.notifier.shown, hasLength(1));

        // A day after the first warning: a reminder.
        f.later(const Duration(hours: 4));
        await f.check.run();
        expect(f.notifier.shown, hasLength(2));
      },
    );
  });

  group('key rejected (must not spam)', () {
    test('warns at once, once, and again only after a day', () async {
      await f.entries.createLocal(draft);
      f.result = const SendAttemptResult(keyProblem: true);

      await f.check.run();
      expect(f.notifier.shown, [BackgroundAlertReason.keyProblem]);

      for (var i = 0; i < 7; i++) {
        f.later(const Duration(hours: 3));
        await f.check.run();
      }
      expect(f.notifier.shown, hasLength(1));

      f.later(const Duration(hours: 4));
      await f.check.run();
      expect(f.notifier.shown, hasLength(2));
    });

    test('a new kind of problem is shown at once', () async {
      final e = await f.entries.createLocal(draft);
      f.result = const SendAttemptResult(keyProblem: true);
      await f.check.run();

      f.later(const Duration(hours: 3));
      await f.entries.markNeedsAttention(e.localId, 'category_gone');
      await f.check.run();

      expect(f.notifier.shown, [
        BackgroundAlertReason.keyProblem,
        BackgroundAlertReason.needsAttention,
      ]);
    });
  });

  group('recovery', () {
    test('when everything is sent the warning goes away', () async {
      final e = await f.entries.createLocal(draft);
      f.result = const SendAttemptResult(keyProblem: true);
      await f.check.run();
      expect(f.notifier.shown, hasLength(1));
      expect(f.notifier.cleared, 0);

      // The owner fixed the key: this time the entry gets through.
      f.result = const SendAttemptResult();
      f.onSend = () => f.entries.removeLocal(e.localId);
      f.later(const Duration(hours: 3));
      await f.check.run();

      expect(f.notifier.cleared, 1);
      expect(await f.settings.lastAlert(), isNull);
    });

    test(
      'after recovery a new problem is shown at once, not held back',
      () async {
        final e = await f.entries.createLocal(draft);
        f.result = const SendAttemptResult(keyProblem: true);
        await f.check.run();
        f.onSend = () => f.entries.removeLocal(e.localId);
        f.result = const SendAttemptResult();
        f.later(const Duration(hours: 3));
        await f.check.run();

        f.onSend = null;
        await f.entries.createLocal(draft);
        f.result = const SendAttemptResult(keyProblem: true);
        f.later(const Duration(hours: 3));
        await f.check.run();

        expect(f.notifier.shown, hasLength(2));
      },
    );

    test('with nothing to clear, no notification call is made', () async {
      await f.check.run();
      expect(f.notifier.cleared, 0);
    });
  });

  group('when something breaks', () {
    test('a failing send never throws, and the entry stays', () async {
      await f.entries.createLocal(draft);
      f.onSend = () async => throw StateError('boom');

      expect(await f.check.run(), BackgroundOutcome.failed);
      expect(await f.entries.countPending(), 1);
    });

    test('blocked notifications: nothing is remembered, the next check tries again', () async {
      await f.entries.createLocal(draft);
      f.later(const Duration(hours: 30));
      f.notifier.showFailsWith = StateError('blocked');

      expect(await f.check.run(), BackgroundOutcome.failed);
      expect(await f.settings.lastAlert(), isNull);

      f.notifier.showFailsWith = null;
      f.later(const Duration(hours: 3));
      await f.check.run();
      expect(f.notifier.shown, [BackgroundAlertReason.waitingLong]);
    });
  });

  group('privacy', () {
    test('the log has event codes and counts only', () async {
      final e = await f.entries.createLocal(draft);
      await f.entries.markNeedsAttention(e.localId, 'category_gone');
      await f.check.run();

      final text = f.log.entries.map((e) => e.format()).join('\n');
      expect(text, contains('backgroundCheckStart'));
      expect(text, contains('backgroundAlertShown'));
      expect(text, isNot(contains('Bread')));
      expect(text, isNot(contains('1250')));
      expect(text, isNot(contains('a1')));
    });
  });
}
