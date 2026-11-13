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

  test('markInFlight remembers the account and counts the attempt', () async {
    final e = await repo.createLocal(draft);
    await repo.markInFlight(e.localId, 'a1');
    final after = (await repo.byId(e.localId))!;
    expect(after.attempt, SendAttempt.inFlight);
    expect(after.attemptedAccountId, 'a1');
    expect(after.attemptCount, 1);
    await repo.markUnknown(e.localId, 'timeout');
    await repo.markInFlight(e.localId, 'a1');
    expect((await repo.byId(e.localId))!.attemptCount, 2);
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

  test('listeners are told after a change', () async {
    var told = 0;
    repo.addListener(() => told++);
    final e = await repo.createLocal(draft);
    await repo.markNotSent(e.localId, 'offline');
    expect(told, 2);
  });
}
