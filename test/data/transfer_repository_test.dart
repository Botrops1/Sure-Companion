// M7: the repository rules for transfers (two halves, one transaction).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/db/app_database.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/transfer.dart';

import '../support/test_database.dart';

void main() {
  final holder = memoryHolder();
  late EntriesRepository repo;
  late DateTime now;
  setUp(() async {
    final db = await holder.get();
    await db.delete(db.entriesTable).go();
    await db.delete(db.settingsTable).go();
    await db.delete(db.noteHistoryTable).go();
    now = DateTime.utc(2026, 11, 13, 9, 15);
    repo = EntriesRepository(holder, clock: () => now);
  });
  tearDownAll(() => holder.close());

  const draft = TransferDraft(
    fromAccountId: 'a1',
    toAccountId: 'a2',
    currency: 'EUR',
    amountCents: 5000,
    date: '2026-11-13',
    outName: 'Transfer to Test Savings',
    inName: 'Transfer from Test Wallet',
  );

  test('createTransferLocal makes both halves in one go, linked by one group '
      'id, each with its own local id', () async {
    final t = await repo.createTransferLocal(draft);
    expect(t.complete, isTrue);
    expect(t.out!.localId, isNot(t.into!.localId));
    expect(t.out!.transferGroupId, t.groupId);
    expect(t.into!.transferGroupId, t.groupId);
    expect(t.out!.type, EntryType.transferOut);
    expect(t.into!.type, EntryType.transferIn);
    expect(t.out!.accountId, 'a1');
    expect(t.into!.accountId, 'a2');
    expect(t.out!.categoryId, isNull);
    expect(t.out!.signedCents, -5000);
    expect(t.into!.signedCents, 5000);
    expect(t.out!.syncState, SyncState.pendingCreate);
    expect(await repo.lastUsedAccountId(), 'a1');
    expect(await repo.countPendingCreate(), 2);
  });

  test('the out half is sent first even though both were saved in the same '
      'second, and whatever their random ids are', () async {
    // Several transfers, so the random ids would put an in half first now and
    // then.
    for (var i = 0; i < 12; i++) {
      await repo.createTransferLocal(draft);
    }
    final pending = await repo.loadPending();
    expect(pending, hasLength(24));
    final seen = <String>{};
    for (final e in pending) {
      if (e.type == EntryType.transferIn) {
        expect(seen, contains(e.transferGroupId));
      } else {
        seen.add(e.transferGroupId!);
      }
    }
  });

  test('saving a typed note remembers it for the suggestions', () async {
    await repo.createTransferLocal(
      const TransferDraft(
        fromAccountId: 'a1',
        toAccountId: 'a2',
        currency: 'EUR',
        amountCents: 100,
        date: '2026-11-13',
        outName: 'Rent share',
        inName: 'Rent share',
        typedNote: 'Rent share',
      ),
    );
    final db = await holder.get();
    final notes = await db.select(db.noteHistoryTable).get();
    expect(notes.map((n) => n.noteText), ['Rent share']);
  });

  test(
    'a transfer is not counted for category usage (it has no category)',
    () async {
      await repo.createTransferLocal(draft);
      final db = await holder.get();
      expect(await db.select(db.categoryUsageTable).get(), isEmpty);
    },
  );

  test('plan 6.5 edit: a half that did not change is not touched; one that '
      'did becomes one waiting change', () async {
    final t = await repo.createTransferLocal(draft);
    // Pretend both are on the server.
    final db = await holder.get();
    await (db.update(db.entriesTable)).write(
      EntriesTableCompanion(
        syncState: Value(SyncState.synced.dbName),
        serverId: const Value('tx'),
        unsyncedSince: const Value(null),
      ),
    );
    expect(await repo.updateTransferLocal(t.groupId, draft), EditOutcome.saved);
    var after = (await repo.loadTransfer(t.groupId))!;
    expect(after.out!.syncState, SyncState.synced);
    expect(after.into!.syncState, SyncState.synced);

    now = now.add(const Duration(minutes: 5));
    expect(
      await repo.updateTransferLocal(
        t.groupId,
        const TransferDraft(
          fromAccountId: 'a1',
          toAccountId: 'a2',
          currency: 'EUR',
          amountCents: 6000,
          date: '2026-11-13',
          outName: 'Transfer to Test Savings',
          inName: 'Transfer from Test Wallet',
        ),
      ),
      EditOutcome.saved,
    );
    after = (await repo.loadTransfer(t.groupId))!;
    expect(after.out!.syncState, SyncState.pendingUpdate);
    expect(after.into!.syncState, SyncState.pendingUpdate);
    expect(after.out!.amountCents, 6000);
    expect(after.into!.amountCents, 6000);
    expect(after.out!.unsyncedSince!.toUtc(), now);
  });

  test('editing or deleting an unknown group changes nothing', () async {
    expect(await repo.updateTransferLocal('nope', draft), EditOutcome.notFound);
    expect(await repo.requestDeleteTransfer('nope'), DeleteOutcome.notAllowed);
  });

  test('the "web transfer" mark of a matched pair does not make a transfer '
      'made on the phone read-only', () async {
    final t = await repo.createTransferLocal(draft);
    final db = await holder.get();
    await (db.update(db.entriesTable)).write(
      const EntriesTableCompanion(readOnlyReason: Value('web_transfer')),
    );
    final after = (await repo.loadTransfer(t.groupId))!;
    expect(after.out!.isReadOnly, isFalse);
    expect(after.canEdit, isTrue);
    // A split stays read-only whatever the entry is.
    await (db.update(db.entriesTable))
        .write(const EntriesTableCompanion(readOnlyReason: Value('split')));
    expect((await repo.loadTransfer(t.groupId))!.out!.isReadOnly, isTrue);
  });

  test('partnerOf finds the other half', () async {
    final t = await repo.createTransferLocal(draft);
    expect((await repo.partnerOf(t.out!))!.localId, t.into!.localId);
    expect((await repo.partnerOf(t.into!))!.localId, t.out!.localId);
  });
}
