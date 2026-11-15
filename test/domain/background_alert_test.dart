// The "no spam" rules of the background check (issue #17), as a pure function.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/background_alert.dart';
import 'package:sure_companion/domain/entry.dart';

final now = DateTime.utc(2026, 11, 15, 12);

WaitingFacts facts({
  int pending = 0,
  int attention = 0,
  Duration waited = Duration.zero,
}) => WaitingFacts(
  pending: pending,
  needsAttention: attention,
  oldestWaitingSince: pending == 0 ? null : now.subtract(waited),
);

AlertDecision decide(
  WaitingFacts f, {
  bool keyProblem = false,
  ShownAlert? last,
  DateTime? at,
}) => decideAlert(
  facts: f,
  keyProblem: keyProblem,
  now: at ?? now,
  lastShown: last,
);

BackgroundAlertReason? shown(AlertDecision d) =>
    d is ShowAlert ? d.reason : null;

void main() {
  group('what is worth a warning', () {
    test('nothing waiting: nothing to say', () {
      expect(decide(facts()), isA<ClearAlert>());
    });

    test('entries waiting for a short time are not worth a warning', () {
      expect(
        decide(
          facts(pending: 2, waited: const Duration(hours: 23, minutes: 59)),
        ),
        isA<ClearAlert>(),
      );
    });

    test('entries waiting for more than 24 hours are', () {
      expect(
        shown(
          decide(
            facts(pending: 1, waited: const Duration(hours: 24, minutes: 1)),
          ),
        ),
        BackgroundAlertReason.waitingLong,
      );
    });

    test('no network is NOT a failure: a short wait stays quiet', () {
      // "No network" is not passed as a key problem at all.
      expect(
        decide(facts(pending: 3, waited: const Duration(hours: 5))),
        isA<ClearAlert>(),
      );
    });

    test(
      'a refused key is worth a warning at once, however short the wait',
      () {
        expect(
          shown(
            decide(
              facts(pending: 1, waited: const Duration(minutes: 3)),
              keyProblem: true,
            ),
          ),
          BackgroundAlertReason.keyProblem,
        );
      },
    );

    test('a key problem with nothing waiting is not worth one', () {
      expect(decide(facts(), keyProblem: true), isA<ClearAlert>());
    });

    test('entries that need attention are, even when nothing else waits', () {
      expect(
        shown(decide(facts(attention: 1))),
        BackgroundAlertReason.needsAttention,
      );
    });

    test('with several reasons the most important one is named', () {
      final all = facts(
        pending: 2,
        attention: 1,
        waited: const Duration(days: 3),
      );
      expect(
        shown(decide(all, keyProblem: true)),
        BackgroundAlertReason.needsAttention,
      );
      final noAttention = facts(pending: 2, waited: const Duration(days: 3));
      expect(
        shown(decide(noAttention, keyProblem: true)),
        BackgroundAlertReason.keyProblem,
      );
      expect(shown(decide(noAttention)), BackgroundAlertReason.waitingLong);
    });
  });

  group('no repeating', () {
    final long = facts(pending: 1, waited: const Duration(days: 2));

    test('the same warning is not shown again within a day', () {
      final last = ShownAlert(
        BackgroundAlertReason.waitingLong,
        now.subtract(const Duration(hours: 23, minutes: 59)),
      );
      expect(decide(long, last: last), isA<KeepAlert>());
    });

    test('the same warning is shown again after a day', () {
      final last = ShownAlert(
        BackgroundAlertReason.waitingLong,
        now.subtract(const Duration(hours: 24)),
      );
      expect(
        shown(decide(long, last: last)),
        BackgroundAlertReason.waitingLong,
      );
    });

    test('another reason is shown at once', () {
      final last = ShownAlert(
        BackgroundAlertReason.waitingLong,
        now.subtract(const Duration(minutes: 5)),
      );
      expect(
        shown(decide(long, keyProblem: true, last: last)),
        BackgroundAlertReason.keyProblem,
      );
    });

    test('when everything is fine the warning is cleared', () {
      final last = ShownAlert(BackgroundAlertReason.keyProblem, now);
      expect(decide(facts(), last: last), isA<ClearAlert>());
    });

    test('a clock that went backwards does not show a warning twice', () {
      final last = ShownAlert(
        BackgroundAlertReason.waitingLong,
        now.add(const Duration(hours: 2)),
      );
      expect(decide(long, last: last), isA<KeepAlert>());
    });
  });

  group('WaitingFacts.from', () {
    Entry entry(
      SyncState state, {
      DateTime? since,
      SendAttempt attempt = SendAttempt.none,
      DateTime? lastAttemptAt,
    }) => Entry(
      localId: state.name + (since?.toIso8601String() ?? ''),
      type: EntryType.expense,
      accountId: 'a1',
      amountCents: 1250,
      currency: 'EUR',
      date: '2026-11-15',
      name: 'x',
      syncState: state,
      attempt: attempt,
      createdAt: now.subtract(const Duration(days: 9)),
      unsyncedSince: since,
      lastAttemptAt: lastAttemptAt,
    );

    test('counts waiting and attention apart and finds the oldest wait', () {
      final f = WaitingFacts.from([
        entry(
          SyncState.pendingCreate,
          since: now.subtract(const Duration(hours: 2)),
        ),
        entry(
          SyncState.pendingUpdate,
          since: now.subtract(const Duration(hours: 30)),
        ),
        entry(
          SyncState.pendingDelete,
          since: now.subtract(const Duration(hours: 1)),
        ),
        entry(SyncState.needsAttention),
        entry(SyncState.synced),
      ], now);
      expect(f.pending, 3);
      expect(f.needsAttention, 1);
      expect(f.oldestWaitingSince, now.subtract(const Duration(hours: 30)));
      expect(f.sendingNow, isFalse);
    });

    test(
      'an entry with no "waiting since" counts from when it was created',
      () {
        final f = WaitingFacts.from([entry(SyncState.pendingCreate)], now);
        expect(f.oldestWaitingSince, now.subtract(const Duration(days: 9)));
      },
    );

    test('a request that left a moment ago means "sending now"', () {
      final f = WaitingFacts.from([
        entry(
          SyncState.pendingCreate,
          attempt: SendAttempt.inFlight,
          lastAttemptAt: now.subtract(const Duration(seconds: 30)),
        ),
      ], now);
      expect(f.sendingNow, isTrue);
    });

    test('an old in-flight mark (the app was killed) is not "sending now"', () {
      final f = WaitingFacts.from([
        entry(
          SyncState.pendingCreate,
          attempt: SendAttempt.inFlight,
          lastAttemptAt: now.subtract(const Duration(minutes: 10)),
        ),
      ], now);
      expect(f.sendingNow, isFalse);
    });
  });
}
