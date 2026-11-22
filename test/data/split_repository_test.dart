// How the phone's database holds a split entry (plan 14, "Split entries"):
// saved in one step with its lines, kept waiting until the split is sent,
// recorded with the ids of its parts, and never shown next to its own parts.
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_transaction.dart';
import 'package:sure_companion/data/db/app_database.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/split_lines.dart';

import '../support/test_database.dart';

const _november = DatePeriod('2026-11-01', '2026-11-30');

void main() {
  final holder = memoryHolder();
  late EntriesRepository repo;
  late DateTime now;
  setUp(() async {
    final db = await holder.get();
    await db.delete(db.entriesTable).go();
    await db.delete(db.categoryUsageTable).go();
    await db.delete(db.settingsTable).go();
    now = DateTime.utc(2026, 11, 13, 9, 15);
    repo = EntriesRepository(holder, clock: () => now);
  });
  tearDownAll(() => holder.close());

  const lines = [
    SplitLine(categoryId: 'c1', cents: 3000),
    SplitLine(categoryId: 'c2', cents: 2050),
  ];
  const draft = EntryDraft(
    type: EntryType.expense,
    accountId: 'a1',
    currency: 'EUR',
    amountCents: 5050,
    date: '2026-11-13',
    categoryId: 'c1',
    name: 'Online order',
    splits: lines,
  );

  /// What Sure shows for a transaction (the shape of `_transaction.json.jbuilder`).
  ApiTransaction server(
    String id, {
    required int cents,
    String category = 'c1',
    bool parent = false,
    String? externalId,
  }) => ApiTransaction.fromJson(
    jsonDecode(
      jsonEncode({
        'id': id,
        'date': '2026-11-13',
        'amount_cents': cents,
        'classification': 'expense',
        'currency': 'EUR',
        'name': 'Online order',
        'account': {'id': 'a1'},
        'category': {'id': category},
        'tags': <Object>[],
        'split_parent': parent,
        'external_id': externalId,
        'source': externalId == null ? null : 'sure_companion',
      }),
    ),
    alreadyExisted: false,
  )!;

  test(
    'createLocal keeps the lines and the first category, in one row',
    () async {
      final entry = await repo.createLocal(draft);
      expect(entry.categoryId, 'c1');
      expect(entry.amountCents, 5050);
      expect(entry.splitLines, lines);
      expect(entry.splitSent, isFalse);
      expect(entry.hasPendingSplit, isTrue);
      expect(entry.syncState, SyncState.pendingCreate);
      expect(entry.categoryIds, ['c1', 'c2']);
    },
  );

  test('an entry without a split has none, and one category', () async {
    final entry = await repo.createLocal(
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 100,
        date: '2026-11-13',
        categoryId: 'c1',
        name: 'Bread',
      ),
    );
    expect(entry.splitLines, isNull);
    expect(entry.hasPendingSplit, isFalse);
    expect(entry.categoryIds, ['c1']);
  });

  test('the server holds the entry but not its split yet: it keeps waiting, '
      'it is not "synced"', () async {
    final entry = await repo.createLocal(draft);
    final result = await repo.settleCreated(
      entry,
      'a1',
      server('tx-1', cents: 5050, externalId: entry.localId),
    );
    expect(result, Settled.synced);
    final after = (await repo.byId(entry.localId))!;
    expect(after.serverId, 'tx-1');
    expect(after.syncState, SyncState.pendingUpdate);
    expect(after.isWaiting, isTrue);
    expect(after.hasPendingSplit, isTrue);
    expect(await repo.countPending(), 1);
  });

  test('markSplitSent: synced, read-only, the parts\' ids kept in line '
      'order', () async {
    final entry = await repo.createLocal(draft);
    await repo.settleCreated(
      entry,
      'a1',
      server('tx-1', cents: 5050, externalId: entry.localId),
    );
    // The server lists the parts in the other order.
    await repo.markSplitSent(entry.localId, [
      server('part-b', cents: 2050, category: 'c2'),
      server('part-a', cents: 3000),
    ]);
    final after = (await repo.byId(entry.localId))!;
    expect(after.syncState, SyncState.synced);
    expect(after.splitSent, isTrue);
    expect(after.isReadOnly, isTrue);
    expect(after.splitLines!.map((l) => l.serverId), ['part-a', 'part-b']);
    expect(await repo.countPending(), 0);
  });

  test('a copy of a part that was downloaded before is removed when the split '
      'is recorded, and later downloads skip the parts', () async {
    final entry = await repo.createLocal(draft);
    await repo.settleCreated(
      entry,
      'a1',
      server('tx-1', cents: 5050, externalId: entry.localId),
    );
    final partA = server('part-a', cents: 3000);
    final partB = server('part-b', cents: 2050, category: 'c2');
    // A download that came before the phone knew about the split: the parts
    // look like two ordinary entries.
    await repo.mergeServerTransactions(
      [server('tx-1', cents: 5050, parent: true), partA, partB],
      accountIds: {'a1'},
      period: _november,
      complete: true,
    );
    expect(await repo.loadHistory(_november), hasLength(3));

    await repo.markSplitSent(entry.localId, [partA, partB]);
    final history = await repo.loadHistory(_november);
    expect(history, hasLength(1));
    expect(history.single.localId, entry.localId);

    // The next download lists them again: still one entry.
    final report = await repo.mergeServerTransactions(
      [server('tx-1', cents: 5050, parent: true), partA, partB],
      accountIds: {'a1'},
      period: _november,
      complete: true,
    );
    expect(report.added, 0);
    expect(await repo.loadHistory(_november), hasLength(1));
  });

  test('editing the lines of an entry that waits: the new lines are stored and '
      'the usage of a new category is counted once', () async {
    final entry = await repo.createLocal(draft);
    now = now.add(const Duration(seconds: 1));
    const next = [
      SplitLine(categoryId: 'c1', cents: 1000),
      SplitLine(categoryId: 'c3', cents: 4050),
    ];
    final outcome = await repo.updateLocal(
      entry.localId,
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 5050,
        date: '2026-11-13',
        categoryId: 'c1',
        name: 'Online order',
        splits: next,
      ),
    );
    expect(outcome, EditOutcome.saved);
    expect((await repo.byId(entry.localId))!.splitLines, next);
    final db = await holder.get();
    final usage = {
      for (final u in await db.select(db.categoryUsageTable).get())
        u.categoryId: u.useCount90d,
    };
    expect(usage, {'c1': 1, 'c2': 1, 'c3': 1});
  });

  test('taking the split away from an entry that waits', () async {
    final entry = await repo.createLocal(draft);
    now = now.add(const Duration(seconds: 1));
    await repo.updateLocal(
      entry.localId,
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 5050,
        date: '2026-11-13',
        categoryId: 'c1',
        name: 'Online order',
      ),
    );
    final after = (await repo.byId(entry.localId))!;
    expect(after.splitLines, isNull);
    expect(after.hasPendingSplit, isFalse);
  });

  test(
    'a damaged stored split reads as "no split", never as a crash',
    () async {
      final entry = await repo.createLocal(draft);
      final db = await holder.get();
      await (db.update(db.entriesTable)
            ..where((t) => t.localId.equals(entry.localId)))
          .write(const EntriesTableCompanion(splitLines: Value('{broken')));
      final after = (await repo.byId(entry.localId))!;
      expect(after.splitLines, isNull);
      expect((await repo.loadHistory(_november)), hasLength(1));
    },
  );
}
