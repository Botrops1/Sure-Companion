// M5: the repository's edit, delete, resolve and download rules, one by one,
// without a server (plan 6.5, 6.4 rules 4 and 5, 7, 6.2 step 5).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_transaction.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/domain/entry.dart';

import '../support/test_database.dart';

const _november = DatePeriod('2026-11-01', '2026-11-30');

void main() {
  final holder = memoryHolder();
  late EntriesRepository repo;
  late DateTime now;
  var told = 0;

  setUp(() async {
    final db = await holder.get();
    await db.delete(db.entriesTable).go();
    await db.delete(db.settingsTable).go();
    now = DateTime.utc(2026, 11, 13, 9, 15);
    repo = EntriesRepository(holder, clock: () => now);
    told = 0;
    repo.addListener(() => told++);
  });
  tearDownAll(() => holder.close());

  EntryDraft draft({
    int cents = 1250,
    String name = 'Bread',
    String account = 'a1',
    String category = 'c1',
    String date = '2026-11-13',
  }) => EntryDraft(
    type: EntryType.expense,
    accountId: account,
    currency: 'EUR',
    amountCents: cents,
    date: date,
    categoryId: category,
    name: name,
  );

  ApiTransaction server({
    String id = 'tx-1',
    int cents = 1250,
    String name = 'Bread',
    String account = 'a1',
    String? external,
    String? source,
    String date = '2026-11-13',
    String? readOnly,
    List<String> tags = const [],
    String? kind,
    bool excluded = false,
  }) => ApiTransaction.fromJson(
    jsonDecode(
      jsonEncode({
        'id': id,
        'date': date,
        'amount_cents': cents,
        'classification': 'expense',
        'currency': 'EUR',
        'name': name,
        'account': {'id': account},
        'category': {'id': 'c1'},
        'merchant': null,
        'tags': [
          for (final t in tags) {'id': t},
        ],
        'external_id': external,
        'source': source,
        'split_parent': readOnly == 'split',
        'transfer': readOnly == 'web_transfer' ? {'id': 'x'} : null,
        'kind': ?kind,
        'excluded': excluded,
      }),
    ),
    alreadyExisted: false,
  )!;

  /// A synced entry, as if the server had it.
  Future<Entry> synced({int cents = 1250, String name = 'Bread'}) async {
    final e = await repo.createLocal(draft(cents: cents, name: name));
    await repo.markSynced(e.localId, server(cents: cents, name: name));
    return (await repo.byId(e.localId))!;
  }

  group('updateLocal', () {
    test('a waiting entry stays a waiting create, and its unclear state and '
        'locked account are not touched', () async {
      final e = await repo.createLocal(draft());
      await repo.markInFlight(e.localId, 'a1');
      await repo.markUnknown(e.localId, 'timeout');
      expect(
        await repo.updateLocal(e.localId, draft(cents: 999, account: 'a2')),
        EditOutcome.saved,
      );
      final after = (await repo.byId(e.localId))!;
      expect(after.syncState, SyncState.pendingCreate);
      expect(after.amountCents, 999);
      expect(after.accountId, 'a2');
      expect(after.attempt, SendAttempt.unknown);
      expect(after.attemptedAccountId, 'a1');
    });

    test('a synced entry becomes one pending change; "unsynced since" is the '
        'first change, not the last', () async {
      final e = await synced();
      await repo.updateLocal(e.localId, draft(cents: 2000));
      final first = (await repo.byId(e.localId))!;
      expect(first.syncState, SyncState.pendingUpdate);
      expect(first.unsyncedSince!.isAtSameMomentAs(now), isTrue);
      now = now.add(const Duration(hours: 1));
      await repo.updateLocal(e.localId, draft(cents: 3000));
      final second = (await repo.byId(e.localId))!;
      expect(second.syncState, SyncState.pendingUpdate);
      expect(second.amountCents, 3000);
      expect(second.unsyncedSince, first.unsyncedSince);
      // The version the server had is kept for the check before the upload.
      expect(second.serverVersion!.amountCents, 1250);
    });

    test('saving the same values changes and tells nothing', () async {
      final e = await synced();
      told = 0;
      expect(await repo.updateLocal(e.localId, draft()), EditOutcome.saved);
      expect((await repo.byId(e.localId))!.syncState, SyncState.synced);
      expect(told, 0);
    });

    test('a problem goes back to waiting: a create if the server does not '
        'have the entry, else a change', () async {
      final a = await repo.createLocal(draft());
      await repo.markNeedsAttention(a.localId, 'validation_failed');
      await repo.updateLocal(a.localId, draft(cents: 1));
      var after = (await repo.byId(a.localId))!;
      expect(after.syncState, SyncState.pendingCreate);
      expect(after.lastError, isNull);

      final b = await synced();
      await repo.markNeedsAttention(b.localId, 'validation_failed');
      await repo.updateLocal(b.localId, draft(cents: 1));
      after = (await repo.byId(b.localId))!;
      expect(after.syncState, SyncState.pendingUpdate);
    });

    test(
      'read-only entries and entries being deleted cannot be edited',
      () async {
        final e = await synced();
        await repo.requestDelete(e.localId);
        expect(
          await repo.updateLocal(e.localId, draft(cents: 5)),
          EditOutcome.notEditable,
        );
        expect((await repo.byId(e.localId))!.amountCents, 1250);

        await repo.mergeServerTransactions(
          [server(id: 'tx-split', readOnly: 'split')],
          accountIds: {'a1'},
          period: _november,
          complete: true,
        );
        final split = (await repo.loadHistory(_november))
            .firstWhere((e) => e.serverId == 'tx-split');
        expect(
          await repo.updateLocal(split.localId, draft(cents: 5)),
          EditOutcome.notEditable,
        );
        expect(await repo.updateLocal('nope', draft()), EditOutcome.notFound);
      },
    );
  });

  group('requestDelete', () {
    test(
      'rule 5: never sent, removed at once; nothing else is changed',
      () async {
        final keep = await repo.createLocal(draft(name: 'Keep'));
        final gone = await repo.createLocal(draft(name: 'Gone'));
        expect(
          await repo.requestDelete(gone.localId),
          DeleteOutcome.removedLocally,
        );
        expect(await repo.byId(gone.localId), isNull);
        expect(await repo.byId(keep.localId), isNotNull);
      },
    );

    test('rule 4: an unclear create is NOT removed; it is queued, keeping '
        'its unclear state and its locked account', () async {
      final e = await repo.createLocal(draft());
      await repo.markInFlight(e.localId, 'a1');
      await repo.markUnknown(e.localId, 'timeout');
      expect(await repo.requestDelete(e.localId), DeleteOutcome.queued);
      final after = (await repo.byId(e.localId))!;
      expect(after.syncState, SyncState.pendingDelete);
      expect(after.serverId, isNull);
      expect(after.attempt, SendAttempt.unknown);
      expect(after.attemptedAccountId, 'a1');
    });

    test(
      'an entry on the server is queued; asking again changes nothing',
      () async {
        final e = await synced();
        expect(await repo.requestDelete(e.localId), DeleteOutcome.queued);
        final first = (await repo.byId(e.localId))!;
        now = now.add(const Duration(minutes: 5));
        expect(await repo.requestDelete(e.localId), DeleteOutcome.queued);
        final second = (await repo.byId(e.localId))!;
        expect(second.unsyncedSince, first.unsyncedSince);
        expect(second.serverId, first.serverId);
      },
    );

    test('read-only entries and unknown ids are refused', () async {
      await repo.mergeServerTransactions(
        [server(readOnly: 'web_transfer')],
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      final transfer = (await repo.loadHistory(_november)).single;
      expect(
        await repo.requestDelete(transfer.localId),
        DeleteOutcome.notAllowed,
      );
      expect(await repo.requestDelete('nope'), DeleteOutcome.notAllowed);
      expect(await repo.byId(transfer.localId), isNotNull);
    });
  });

  group('the user\'s answers on the resolve screen', () {
    Future<Entry> conflicted() async {
      final e = await synced();
      await repo.updateLocal(e.localId, draft(name: 'Rolls'));
      await repo.markChangedOnServer(
        e.localId,
        EntryError.conflict,
        server(cents: 7777),
      );
      return (await repo.byId(e.localId))!;
    }

    test(
      'keep server version: the phone takes over the server values',
      () async {
        final e = await conflicted();
        expect(await repo.keepServerVersion(e.localId), isTrue);
        final after = (await repo.byId(e.localId))!;
        expect(after.syncState, SyncState.synced);
        expect(after.amountCents, 7777);
        expect(after.name, 'Bread');
        expect(after.lastError, isNull);
        expect(after.unsyncedSince, isNull);
      },
    );

    test('keep phone version: a change waits again; the stored server '
        'version is the one the problem was found with', () async {
      final e = await conflicted();
      expect(await repo.keepPhoneVersion(e.localId), isTrue);
      final after = (await repo.byId(e.localId))!;
      expect(after.syncState, SyncState.pendingUpdate);
      expect(after.name, 'Rolls');
      expect(after.serverVersion!.amountCents, 7777);
      expect(after.lastError, isNull);
    });

    test('only entries that need attention (and the server has) can be '
        'answered', () async {
      final plain = await synced();
      expect(await repo.keepServerVersion(plain.localId), isFalse);
      expect(await repo.keepPhoneVersion(plain.localId), isFalse);
      expect(await repo.recreate(plain.localId), isFalse);
      expect(await repo.discard(plain.localId), isFalse);
      final waiting = await repo.createLocal(draft());
      expect(await repo.discard(waiting.localId), isFalse);
      expect(await repo.recreate(waiting.localId), isFalse);
      expect(await repo.byId(waiting.localId), isNotNull);
    });

    test(
      're-create: no server id, a fresh external_id, waiting as a create',
      () async {
        final e = await synced();
        await repo.updateLocal(e.localId, draft(cents: 2000));
        await repo.markGoneOnServer(e.localId);
        expect(await repo.recreate(e.localId), isTrue);
        final after = (await repo.byId(e.localId))!;
        expect(after.syncState, SyncState.pendingCreate);
        expect(after.serverId, isNull);
        expect(after.baseSnapshot, isNull);
        expect(after.externalId, isNotNull);
        expect(after.externalId, isNot(after.localId));
        expect(after.sendId, after.externalId);
        expect(after.attempt, SendAttempt.none);
      },
    );

    test('discard removes only that entry', () async {
      final e = await synced(name: 'One');
      final other = await synced(name: 'Two');
      await repo.markGoneOnServer(e.localId);
      expect(await repo.discard(e.localId), isTrue);
      expect(await repo.byId(e.localId), isNull);
      expect(await repo.byId(other.localId), isNotNull);
    });
  });

  group('the answer of the server decides what the row becomes', () {
    test(
      'an edit made while the create was on its way is kept (rule 1)',
      () async {
        final sent = await repo.createLocal(draft());
        await repo.updateLocal(sent.localId, draft(cents: 4000));
        final result = await repo.settleCreated(
          sent,
          'a1',
          server(cents: 1250),
        );
        expect(result, Settled.changeFollows);
        final after = (await repo.byId(sent.localId))!;
        expect(after.syncState, SyncState.pendingUpdate);
        expect(after.amountCents, 4000);
        expect(after.serverId, 'tx-1');
      },
    );

    test('a delete asked meanwhile stays a delete, now with the id', () async {
      final sent = await repo.createLocal(draft());
      await repo.markInFlight(sent.localId, 'a1');
      await repo.requestDelete(sent.localId);
      final result = await repo.settleCreated(sent, 'a1', server());
      expect(result, Settled.deleting);
      final after = (await repo.byId(sent.localId))!;
      expect(after.syncState, SyncState.pendingDelete);
      expect(after.serverId, 'tx-1');
      expect(after.attempt, SendAttempt.none);
    });

    test('rule 3: the server has it in the locked account; the phone wants '
        'another: a change (the move) follows', () async {
      final sent = await repo.createLocal(draft());
      await repo.updateLocal(sent.localId, draft(account: 'a2'));
      final result = await repo.settleCreated(sent, 'a1', server());
      expect(result, Settled.changeFollows);
      expect((await repo.byId(sent.localId))!.accountId, 'a2');
    });

    test('values that are not what was sent need the user', () async {
      final sent = await repo.createLocal(draft());
      final result = await repo.settleCreated(sent, 'a1', server(cents: 9999));
      expect(result, Settled.differs);
      final after = (await repo.byId(sent.localId))!;
      expect(after.syncState, SyncState.needsAttention);
      expect(after.lastError, EntryError.differsFromServer);
      expect(after.serverVersion!.amountCents, 9999);
    });

    test('a changed row that matches the answer is synced', () async {
      final e = await synced();
      await repo.updateLocal(e.localId, draft(cents: 2000));
      final sent = (await repo.byId(e.localId))!;
      final result = await repo.settleUpdated(sent, server(cents: 2000));
      expect(result, Settled.synced);
      expect((await repo.byId(e.localId))!.syncState, SyncState.synced);
    });
  });

  group('the download merge (plan 6.2 step 5)', () {
    test('Sure\'s kind and excluded mark are stored, and a change of only '
        'these fills them in (issue #106)', () async {
      await repo.mergeServerTransactions(
        [
          server(id: 'a', kind: 'loan_payment'),
          server(id: 'b', excluded: true),
          server(id: 'c'),
        ],
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      final all = await repo.loadHistory(_november);
      Entry byServer(String id) => all.firstWhere((e) => e.serverId == id);
      expect(byServer('a').kind, 'loan_payment');
      expect(byServer('a').excluded, isFalse);
      expect(byServer('b').excluded, isTrue);
      expect(byServer('c').kind, isNull);

      // A row stored before version 14 has no kind: the next download fills
      // it in although nothing else changed.
      final report = await repo.mergeServerTransactions(
        [
          server(id: 'a', kind: 'loan_payment'),
          server(id: 'b', excluded: true),
          server(id: 'c', kind: 'one_time'),
        ],
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      expect(report.updated, 1);
      final c = (await repo.loadHistory(
        _november,
      )).firstWhere((e) => e.serverId == 'c');
      expect(c.kind, 'one_time');
    });

    test('an entry the phone sent gets the kind from the answer', () async {
      final e = await repo.createLocal(draft());
      await repo.markSynced(e.localId, server(kind: 'standard'));
      expect((await repo.byId(e.localId))!.kind, 'standard');
    });

    test('two downloads in a row change nothing the second time', () async {
      final list = [server(id: 'a'), server(id: 'b', cents: 300)];
      final first = await repo.mergeServerTransactions(
        list,
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      expect(first.added, 2);
      told = 0;
      final second = await repo.mergeServerTransactions(
        list,
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      expect(second.total, 0);
      expect(told, 0, reason: 'nobody is told when nothing changed');
    });

    test(
      'a vanished entry of another account or period is left alone',
      () async {
        await repo.mergeServerTransactions(
          [
            server(id: 'x1', account: 'a1'),
            server(id: 'x2', account: 'a2'),
            server(id: 'x3', date: '2026-10-05'),
          ],
          accountIds: {'a1', 'a2'},
          period: const DatePeriod('2026-10-01', '2026-11-30'),
          complete: true,
        );
        // Only a1 and only November are looked at: x2 (other account) and x3
        // (October) are outside of what this download covers.
        final report = await repo.mergeServerTransactions(
          const [],
          accountIds: {'a1'},
          period: _november,
          complete: true,
        );
        expect(report.removed, 1);
        final left = await repo.loadHistory(
          const DatePeriod('2026-01-01', '2026-12-31'),
        );
        expect(left.map((e) => e.serverId).toSet(), {'x2', 'x3'});
      },
    );

    test('an incomplete list never removes anything', () async {
      await repo.mergeServerTransactions(
        [server(id: 'x1')],
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      final report = await repo.mergeServerTransactions(
        const [],
        accountIds: {'a1'},
        period: _november,
        complete: false,
      );
      expect(report.removed, 0);
      expect(await repo.loadHistory(_november), hasLength(1));
    });

    test('tags and merchant from the web app are kept on the row', () async {
      await repo.mergeServerTransactions(
        [
          server(id: 'x1', tags: ['t1', 't2']),
        ],
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      final db = await holder.get();
      final row = await db.select(db.entriesTable).getSingle();
      expect(jsonDecode(row.tagIds), ['t1', 't2']);
      expect(row.origin, 'server');
    });

    test('a pending delete is not undone by a download', () async {
      final e = await synced();
      await repo.requestDelete(e.localId);
      await repo.mergeServerTransactions(
        [server(cents: 4242)],
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      final after = (await repo.byId(e.localId))!;
      expect(after.syncState, SyncState.pendingDelete);
      expect(after.amountCents, 1250);
    });
  });

  group('the history list', () {
    test('this period newest first, plus everything that is not on the '
        'server, minus what is being deleted', () async {
      final a = await repo.createLocal(
        draft(name: 'Today', date: '2026-11-13'),
      );
      final b = await repo.createLocal(
        draft(name: 'Earlier', date: '2026-11-02'),
      );
      final old = await repo.createLocal(
        draft(name: 'Old and waiting', date: '2026-09-01'),
      );
      final oldSynced = await repo.createLocal(
        draft(name: 'Old and synced', date: '2026-09-02'),
      );
      await repo.markSynced(oldSynced.localId, server(id: 'tx-old'));
      final deleting = await synced(name: 'Deleting');
      await repo.requestDelete(deleting.localId);

      final names = (await repo.loadHistory(_november)).map((e) => e.name);
      expect(names, ['Today', 'Earlier', 'Old and waiting']);
      expect(a.localId, isNot(b.localId));
      expect(old.syncState, SyncState.pendingCreate);
    });

    test('loadPending and countPending: create, change and delete', () async {
      final a = await repo.createLocal(draft());
      final b = await synced();
      await repo.updateLocal(b.localId, draft(cents: 2000));
      final c = await synced(name: 'C');
      await repo.requestDelete(c.localId);
      await synced(name: 'Fine');
      final pending = await repo.loadPending();
      expect(pending.map((e) => e.localId).toSet(), {
        a.localId,
        b.localId,
        c.localId,
      });
      expect(await repo.countPending(), 3);
    });
  });
}
