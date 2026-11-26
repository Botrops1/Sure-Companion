import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/db/app_database.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/domain/entry.dart';

import '../support/test_database.dart';

void main() {
  final holder = memoryHolder();
  late EntriesRepository repo;
  late DateTime now;
  setUp(() async {
    final db = await holder.get();
    await db.delete(db.entriesTable).go();
    await db.delete(db.settingsTable).go();
    now = DateTime.utc(2026, 11, 13, 9, 15);
    repo = EntriesRepository(holder, clock: () => now);
  });
  tearDownAll(() => holder.close());

  const draft = EntryDraft(
    type: EntryType.expense,
    accountId: 'a1',
    currency: 'EUR',
    amountCents: 1250,
    date: '2026-11-13',
    categoryId: 'c1',
    name: 'Bread',
  );

  test('createLocal stores a waiting entry with a random UUID', () async {
    final a = await repo.createLocal(draft);
    final b = await repo.createLocal(draft);
    expect(a.localId, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(a.localId, isNot(b.localId));
    expect(a.syncState, SyncState.pendingCreate);
    expect(a.attempt, SendAttempt.none);
    expect(a.serverId, isNull);
    expect(a.attemptCount, 0);
    expect(a.unsyncedSince!.toUtc(), now);
    expect(a.type, EntryType.expense);
    expect(a.money.cents, 1250);
    expect(a.date, '2026-11-13');
  });

  test(
    'createLocal writes the entry and the last used account together',
    () async {
      await repo.createLocal(draft);
      expect(await repo.lastUsedAccountId(), 'a1');
      expect(await repo.countNotSynced(), 1);
    },
  );

  test('a failing write leaves nothing behind (one transaction)', () async {
    // A name column that is NULL cannot be written: build the failure by
    // inserting a duplicate primary key through the same transaction path.
    final db = await holder.get();
    final first = await repo.createLocal(draft);
    await expectLater(
      db.transaction(() async {
        await db.customStatement(
          "UPDATE settings SET value = 'x' WHERE key = 'last_used_account_id'",
        );
        // Violates the primary key: the whole transaction must roll back.
        await db.customStatement(
          'INSERT INTO entries (local_id, type, account_id, amount_cents, '
          "currency, date, name, origin, sync_state, created_at, updated_at) "
          "VALUES ('${first.localId}', 'expense', 'a1', 1, 'EUR', "
          "'2026-11-13', 'x', 'phone', 'pending_create', 0, 0)",
        );
      }),
      throwsA(anything),
    );
    expect(await repo.lastUsedAccountId(), 'a1', reason: 'rolled back');
    expect(await repo.countNotSynced(), 1);
  });

  test('markInFlight remembers the account and the time of the try', () async {
    final e = await repo.createLocal(draft);
    await repo.markInFlight(e.localId, 'a1');
    final after = (await repo.byId(e.localId))!;
    expect(after.attempt, SendAttempt.inFlight);
    expect(after.attemptedAccountId, 'a1');
    expect(after.lastAttemptAt!.toUtc(), now);
    // The counter only counts server errors in a row (plan 6.3), not tries.
    expect(after.attemptCount, 0);
  });

  test('countNotSynced and loadNotSynced ignore synced entries', () async {
    final a = await repo.createLocal(draft);
    now = now.add(const Duration(minutes: 1));
    final b = await repo.createLocal(draft);
    expect(await repo.countNotSynced(), 2);
    final db = await holder.get();
    await (db.update(db.entriesTable)
          ..where((t) => t.localId.equals(a.localId)))
        .write(const EntriesTableCompanion(syncState: Value('synced')));
    expect(await repo.countNotSynced(), 1);
    expect((await repo.loadNotSynced()).map((e) => e.localId), [b.localId]);
  });

  test('loadPendingCreate: only waiting entries, oldest first', () async {
    final a = await repo.createLocal(draft);
    now = now.add(const Duration(minutes: 1));
    final b = await repo.createLocal(draft);
    now = now.add(const Duration(minutes: 1));
    final c = await repo.createLocal(draft);
    await repo.markNeedsAttention(b.localId, 'validation_failed');
    expect((await repo.loadPendingCreate()).map((e) => e.localId), [
      a.localId,
      c.localId,
    ]);
    expect(await repo.countPendingCreate(), 2);
    expect(await repo.countNotSynced(), 3);
  });

  group('the unclear state (plan 6.4 rule 3) is never cleared by accident', () {
    test('a clear refusal puts back what the entry was before', () async {
      final e = await repo.createLocal(draft);
      await repo.markInFlight(e.localId, 'a1');
      await repo.markNotSent(
        e.localId,
        'unauthorized',
        attempt: SendAttempt.unknown,
      );
      var after = (await repo.byId(e.localId))!;
      expect(after.attempt, SendAttempt.unknown);
      expect(after.lastError, 'unauthorized');
      await repo.markInFlight(e.localId, 'a1');
      await repo.markNotSent(e.localId, 'unauthorized');
      after = (await repo.byId(e.localId))!;
      expect(after.attempt, SendAttempt.none, reason: 'it was clear before');
    });

    test('recordNotSent only writes the reason', () async {
      final e = await repo.createLocal(draft);
      await repo.markInFlight(e.localId, 'a1');
      await repo.markUnknown(e.localId, 'network');
      await repo.recordNotSent([e.localId], 'offline');
      final after = (await repo.byId(e.localId))!;
      expect(after.attempt, SendAttempt.unknown);
      expect(after.attemptedAccountId, 'a1');
      expect(after.lastError, 'offline');
    });

    test('recordNotSent writes many at once and says nothing when nothing '
        'changes (it runs at every retry)', () async {
      final a = await repo.createLocal(draft);
      final b = await repo.createLocal(draft);
      var told = 0;
      repo.addListener(() => told++);

      await repo.recordNotSent([a.localId, b.localId], 'offline');
      expect(told, 1, reason: 'one change, one notification');
      expect((await repo.byId(a.localId))!.lastError, 'offline');
      expect((await repo.byId(b.localId))!.lastError, 'offline');

      final db = await holder.get();
      final before = await (db.select(
        db.entriesTable,
      )..where((t) => t.localId.equals(a.localId))).getSingle();
      now = now.add(const Duration(minutes: 1));
      await repo.recordNotSent([a.localId, b.localId], 'offline');
      expect(told, 1, reason: 'already shows this reason');
      final after = await (db.select(
        db.entriesTable,
      )..where((t) => t.localId.equals(a.localId))).getSingle();
      expect(after.updatedAt, before.updatedAt, reason: 'untouched');

      await repo.recordNotSent([a.localId], 'rate_limited');
      expect(told, 2);
      expect((await repo.byId(a.localId))!.lastError, 'rate_limited');
      expect((await repo.byId(b.localId))!.lastError, 'offline');
      await repo.recordNotSent(const [], 'offline'); // nothing to do
      expect(told, 2);
    });

    test(
      'needs attention keeps an unclear send unclear when asked to',
      () async {
        final e = await repo.createLocal(draft);
        await repo.markInFlight(e.localId, 'a1');
        await repo.markUnknown(e.localId, 'server_error', serverErrors: 3);
        await repo.markNeedsAttention(
          e.localId,
          'server_error',
          keepAttempt: true,
        );
        var after = (await repo.byId(e.localId))!;
        expect(after.syncState, SyncState.needsAttention);
        expect(after.attempt, SendAttempt.unknown);
        expect(after.attemptCount, 3);
        // Without it (the server clearly answered) the entry counts as clear.
        await repo.markNeedsAttention(e.localId, 'validation_failed');
        after = (await repo.byId(e.localId))!;
        expect(after.attempt, SendAttempt.none);
      },
    );

    test('resolveStaleInFlight only touches entries left in flight', () async {
      final a = await repo.createLocal(draft);
      final b = await repo.createLocal(draft);
      await repo.markInFlight(a.localId, 'a1');
      expect(await repo.resolveStaleInFlight(), 1);
      expect((await repo.byId(a.localId))!.attempt, SendAttempt.unknown);
      expect((await repo.byId(b.localId))!.attempt, SendAttempt.none);
      expect(await repo.resolveStaleInFlight(), 0);
    });

    test('try again: back to waiting, still unclear, the count starts '
        'again; not for entries the server has or that are fine', () async {
      final e = await repo.createLocal(draft);
      expect(await repo.retryProblem(e.localId), isFalse, reason: 'waiting');
      await repo.markInFlight(e.localId, 'a1');
      await repo.markUnknown(e.localId, 'server_error', serverErrors: 3);
      await repo.markNeedsAttention(
        e.localId,
        'server_error',
        keepAttempt: true,
      );
      expect(await repo.retryProblem(e.localId), isTrue);
      final after = (await repo.byId(e.localId))!;
      expect(after.syncState, SyncState.pendingCreate);
      expect(after.attempt, SendAttempt.unknown);
      expect(after.attemptedAccountId, 'a1');
      expect(after.attemptCount, 0);
      expect(after.lastError, isNull);

      // An entry the server already holds in another form needs a decision.
      final db = await holder.get();
      await db.customStatement(
        "UPDATE entries SET sync_state = 'needs_attention', "
        "server_id = 'tx-1', last_error = 'differs_from_server' "
        "WHERE local_id = '${e.localId}'",
      );
      expect(await repo.retryProblem(e.localId), isFalse);
      expect(await repo.retryProblem('no-such-entry'), isFalse);
    });
  });

  group('what is waiting per account (decision Q18)', () {
    test('signed sums; synced entries and entries the server already has are '
        'left out', () async {
      await repo.createLocal(draft); // -12,50
      await repo.createLocal(
        const EntryDraft(
          type: EntryType.income,
          accountId: 'a1',
          currency: 'EUR',
          amountCents: 5000,
          date: '2026-11-13',
          categoryId: 'c1',
          name: 'Gift',
        ),
      ); // +50,00
      final held = await repo.createLocal(draft);
      final done = await repo.createLocal(draft);
      final db = await holder.get();
      await db.customStatement(
        "UPDATE entries SET sync_state = 'needs_attention', server_id = 'tx-1' "
        "WHERE local_id = '${held.localId}'",
      );
      await db.customStatement(
        "UPDATE entries SET sync_state = 'synced' "
        "WHERE local_id = '${done.localId}'",
      );
      expect(await repo.waitingCentsByAccount(), {'a1': 3750});
    });
  });

  test('listeners are told after a change', () async {
    var told = 0;
    repo.addListener(() => told++);
    final e = await repo.createLocal(draft);
    await repo.markNotSent(e.localId, 'offline');
    expect(told, 2);
  });

  group('a split between two accounts (issue #58)', () {
    const second = EntryDraft(
      type: EntryType.expense,
      accountId: 'a2',
      currency: 'EUR',
      amountCents: 350,
      date: '2026-11-13',
      categoryId: 'c1',
      name: 'Bread',
    );

    test('makes two separate waiting entries, each with its own id', () async {
      final made = await repo.createSplitLocal([draft, second]);
      expect(made, hasLength(2));
      expect(made[0].localId, isNot(made[1].localId));
      expect(made.map((e) => e.accountId), ['a1', 'a2']);
      expect(made.map((e) => e.money.cents), [1250, 350]);
      for (final e in made) {
        expect(e.syncState, SyncState.pendingCreate);
        expect(e.attempt, SendAttempt.none);
        expect(e.type, EntryType.expense);
        expect(e.date, '2026-11-13');
        expect(e.categoryId, 'c1');
        expect(e.name, 'Bread');
        // Nothing links them: no transfer group, each has its own send id.
        expect(e.transferGroupId, isNull);
      }
      expect(made[0].sendId, isNot(made[1].sendId));
      expect(await repo.loadPending(), hasLength(2));
    });

    test('the form opens with the first account next time', () async {
      await repo.createSplitLocal([draft, second]);
      expect(await repo.lastUsedAccountId(), 'a1');
    });

    test('the category is counted once per entry', () async {
      final db = await holder.get();
      Future<int> uses() async => (await db.select(db.categoryUsageTable).get())
          .where((u) => u.categoryId == 'c1')
          .fold<int>(0, (sum, u) => sum + u.useCount90d);
      final before = await uses();
      await repo.createSplitLocal([draft, second]);
      expect(await uses() - before, 2);
    });
  });
}
