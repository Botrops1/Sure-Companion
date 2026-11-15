// M5: editing, deleting and downloading, with a fake server (not a real Sure).
// One test (or more) for every row of the table in plan 6.5, every rule of 6.4
// that concerns edit and delete, the conflict cases of plan 7, and the download
// rules of 6.2 step 5.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_transaction.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/sync_controller.dart';
import 'package:sure_companion/sync/queue_sync.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';
import '../support/log_text.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;
  late ConnectionController connection;
  late SyncController sync;
  late DateTime now;

  Future<void> startApp() async {
    connection = env.newConnection();
    await connection.load();
    await connection.addAddress('https://sure.example.ts.net');
    expect(await connection.submitKey(testKey), KeySubmitResult.success);
    await env.accounts.setSelected('a1', true);
    await env.accounts.setSelected('a2', true);
    sync = env.newSync(connection);
    sure.requests.clear();
  }

  setUp(() async {
    now = DateTime.utc(2026, 11, 13, 9, 15);
    env = AppEnv(clock: () => now);
    env.balanceRefreshDelay = const Duration(milliseconds: 30);
    sure = env.sure;
    sure
      ..setAccount('a1', 'Test Wallet', cents: 10000)
      ..setAccount('a2', 'Test Savings', cents: 5000)
      ..setCategory('c-food', 'Food')
      ..setCategory('c-pay', 'Salary')
      ..setCategory('c-fun', 'Fun');
    await startApp();
  });
  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await env.dispose();
  });

  EntryDraft draft({
    EntryType type = EntryType.expense,
    String accountId = 'a1',
    int cents = 1250,
    String categoryId = 'c-food',
    String name = 'Bread',
    String date = '2026-11-13',
    String? merchantId,
    String? newMerchantName,
    List<String> tagIds = const [],
  }) => EntryDraft(
    type: type,
    accountId: accountId,
    currency: 'EUR',
    amountCents: cents,
    date: date,
    categoryId: categoryId,
    name: name,
    merchantId: merchantId,
    newMerchantName: newMerchantName,
    tagIds: tagIds,
  );

  Future<Entry> byId(String id) async => (await env.entries.byId(id))!;

  /// Saved on the phone only (as if the phone had been offline).
  Future<Entry> saveOnly({EntryDraft? d}) async {
    now = now.add(const Duration(seconds: 1));
    return env.entries.createLocal(d ?? draft());
  }

  /// An entry that is on the server and `synced` on the phone.
  Future<Entry> syncedEntry({EntryDraft? d}) async {
    final e = await saveOnly(d: d);
    await sync.syncNow();
    final entry = await byId(e.localId);
    expect(entry.syncState, SyncState.synced);
    expect(entry.serverId, isNotNull);
    sure.requests.clear();
    return entry;
  }

  Future<List<Entry>> all() => env.entries.loadHistory(_november);

  /// The server's own answer for a transaction, as the app would read it.
  ApiTransaction onServer(String id) => ApiTransaction.fromJson(
    jsonDecode(jsonEncode(sure.transactionById(id))),
    alreadyExisted: true,
  )!;

  Future<void> goOffline() async {
    sure.upHosts.clear();
    await connection.checkConnection(force: true);
    expect(connection.phase, ConnectionPhase.offline);
  }

  void goOnline() => sure.upHosts.add('sure.example.ts.net');

  Future<void> edit(String id, EntryDraft d) async {
    now = now.add(const Duration(seconds: 1));
    expect(await env.entries.updateLocal(id, d), EditOutcome.saved);
  }

  group('plan 6.5 row 1: waiting, never sent', () {
    test('M5 step 1: edited twice offline, only the final version arrives, '
        'as one create', () async {
      await goOffline();
      final e = await saveOnly();
      await edit(e.localId, draft(cents: 1500));
      await edit(e.localId, draft(cents: 1750, name: 'Rolls'));
      expect((await byId(e.localId)).syncState, SyncState.pendingCreate);
      expect(sure.createCalls, isEmpty);

      goOnline();
      await sync.syncNow();
      expect(sure.createdBodies, hasLength(1));
      expect(sure.createdBodies.single['amount'], '17.50');
      expect(sure.createdBodies.single['name'], 'Rolls');
      expect(sure.patchCalls, isEmpty);
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test(
      'delete: removed on the phone, nothing is ever sent (rule 5)',
      () async {
        await goOffline();
        final e = await saveOnly();
        expect(
          await env.entries.requestDelete(e.localId),
          DeleteOutcome.removedLocally,
        );
        expect(await env.entries.byId(e.localId), isNull);
        goOnline();
        await sync.syncNow();
        expect(sure.requests.where((r) => r.method != 'GET'), isEmpty);
        expect(sure.transactions, isEmpty);
      },
    );
  });

  group('plan 6.5 row 2 and plan 6.4 rules 3 and 4: send result unknown', () {
    test('edit while unclear: the retry finds the first version on the server '
        'and the user decides, then the phone version goes up', () async {
      sure.loseCreateResponses = 1; // arrives, answer lost
      final e = await saveOnly();
      await sync.syncNow();
      expect((await byId(e.localId)).attempt, SendAttempt.unknown);
      expect(sure.transactions, hasLength(1));

      await edit(e.localId, draft(cents: 9900));
      await sync.syncNow();
      // Sure returned the first version again (200), nothing was duplicated.
      expect(sure.transactions, hasLength(1));
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.differsFromServer);
      expect(entry.amountCents, 9900);
      expect(entry.serverVersion!.amountCents, 1250);

      // "Keep phone version".
      expect(await env.entries.keepPhoneVersion(e.localId), isTrue);
      await sync.syncNow();
      expect(sure.transactions.single['amount_cents'], 9900);
      entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
    });

    test('rule 4: delete after an unclear create that DID arrive: the create '
        'is sent again, then deleted by its id, no ghost is left', () async {
      sure.loseCreateResponses = 1;
      final e = await saveOnly();
      await sync.syncNow();
      expect(sure.transactions, hasLength(1));

      expect(await env.entries.requestDelete(e.localId), DeleteOutcome.queued);
      final queued = await byId(e.localId);
      expect(queued.syncState, SyncState.pendingDelete);
      expect(queued.serverId, isNull);

      await sync.syncNow();
      // The create came again with the same id (200), then the delete.
      expect(sure.createdBodies.map((b) => b['external_id']), [
        e.localId,
        e.localId,
      ]);
      expect(sure.deleteCalls, hasLength(1));
      expect(sure.transactions, isEmpty);
      expect(await env.entries.byId(e.localId), isNull);
    });

    test('rule 4: delete after an unclear create that did NOT arrive: nothing '
        'is left on the server either', () async {
      sure.failCreateCalls = 1; // never reached the server
      final e = await saveOnly();
      await sync.syncNow();
      expect(sure.transactions, isEmpty);

      await env.entries.requestDelete(e.localId);
      await sync.syncNow();
      expect(sure.transactions, isEmpty);
      expect(await env.entries.byId(e.localId), isNull);
    });

    test('an edit made while the create is on its way is not lost', () async {
      final gate = Completer<void>();
      sure.gateCreate = gate;
      final e = await saveOnly();
      final running = sync.syncNow();
      // Wait until the request is on its way.
      while ((await byId(e.localId)).attempt != SendAttempt.inFlight) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await edit(e.localId, draft(cents: 4000, name: 'Changed meanwhile'));
      sure.gateCreate = null;
      gate.complete();
      await running;
      await sync.syncNow();

      expect(sure.createdBodies, hasLength(1));
      expect(sure.createdBodies.single['amount'], '12.50');
      // The change followed as a normal PATCH.
      expect(sure.patchedBodies.single['amount'], '40.00');
      expect(sure.transactions.single['name'], 'Changed meanwhile');
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test('a delete asked while the create is on its way is not lost', () async {
      final gate = Completer<void>();
      sure.gateCreate = gate;
      final e = await saveOnly();
      final running = sync.syncNow();
      while ((await byId(e.localId)).attempt != SendAttempt.inFlight) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(await env.entries.requestDelete(e.localId), DeleteOutcome.queued);
      sure.gateCreate = null;
      gate.complete();
      await running;
      await sync.syncNow();
      expect(sure.transactions, isEmpty);
      expect(await env.entries.byId(e.localId), isNull);
    });
  });

  group('found by the code review', () {
    test(
      'delete asked while the create is on its way, then the create is '
      'clearly refused: the entry is removed, nothing is created later',
      () async {
        final gate = Completer<void>();
        sure.gateCreate = gate;
        final e = await saveOnly();
        final running = sync.syncNow();
        while ((await byId(e.localId)).attempt != SendAttempt.inFlight) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(
          await env.entries.requestDelete(e.localId),
          DeleteOutcome.queued,
        );
        sure.gateCreate = null;
        sure.readOnlyKeys.add(testKey); // the in-flight create is refused (403)
        gate.complete();
        await running;
        expect(sure.transactions, isEmpty);
        final posts = sure.createCalls.length;

        sure.readOnlyKeys.clear();
        await sync.syncNow();
        // Nothing was created, so there is nothing to find: no new create.
        expect(sure.createCalls, hasLength(posts));
        expect(sure.transactions, isEmpty);
        expect(await env.entries.byId(e.localId), isNull);
      },
    );

    test('a refused delete keeps the wish to delete: "try again" deletes, '
        'never changes', () async {
      final e = await syncedEntry();
      await env.entries.requestDelete(e.localId);
      sure.deleteStatus = 422;
      await sync.syncNow();
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.deleteRejected);
      // It is gone for the user: not in the history, cannot be edited.
      expect(await all(), isEmpty);
      expect(entry.canEdit, isFalse);
      expect(
        await env.entries.updateLocal(e.localId, draft(cents: 5)),
        EditOutcome.notEditable,
      );

      expect(await env.entries.retryProblem(e.localId), isTrue);
      expect((await byId(e.localId)).syncState, SyncState.pendingDelete);
      await sync.syncNow();
      expect(sure.patchCalls, isEmpty);
      expect(sure.transactions, isEmpty);
      expect(await env.entries.byId(e.localId), isNull);
    });

    test('a delete of an unclear entry whose create re-send is refused is '
        'not turned into a create by "try again"', () async {
      sure.loseCreateResponses = 1; // arrived, answer lost
      final e = await saveOnly();
      await sync.syncNow();
      expect(sure.transactions, hasLength(1));
      await env.entries.requestDelete(e.localId);
      sure.createStatus = 422;
      await sync.syncNow();
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.deleteRejected);
      expect(entry.attempt, SendAttempt.unknown, reason: 'still unclear');

      sure.createStatus = null;
      await env.entries.retryProblem(e.localId);
      expect((await byId(e.localId)).syncState, SyncState.pendingDelete);
      await sync.syncNow();
      // The create came again (200, it was there), then the delete.
      expect(sure.transactions, isEmpty);
      expect(await env.entries.byId(e.localId), isNull);
    });

    test('three server errors on the re-send before a delete: "try again" '
        'resumes the delete', () async {
      sure.loseCreateResponses = 1;
      final e = await saveOnly();
      await sync.syncNow();
      await env.entries.requestDelete(e.localId);
      for (var i = 0; i < 3; i++) {
        now = now.add(const Duration(minutes: 1));
        sure.createStatus = 500;
        await sync.syncNow();
      }
      final entry = await byId(e.localId);
      expect(entry.lastError, EntryError.serverErrorDelete);
      sure.createStatus = null;
      await env.entries.retryProblem(e.localId);
      await sync.syncNow();
      expect(sure.transactions, isEmpty);
      expect(await env.entries.byId(e.localId), isNull);
    });

    test('a move that stopped right after the DELETE is finished, not '
        'reported as "deleted in the web app"', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(accountId: 'a2'));
      // What the app did before it was stopped: wrote the fresh id, sent the
      // DELETE (which arrived), and never wrote the new state.
      await env.entries.beginMove(e.localId);
      sure.deleteOnWeb(e.serverId!);

      await sync.syncNow();
      expect(sure.transactions, hasLength(1));
      expect(sure.transactions.single['account']['id'], 'a2');
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(entry.accountId, 'a2');
    });

    test('a synced entry that was once moved is asked about, like any other, '
        'when the web app deletes it', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(accountId: 'a2'));
      await sync.syncNow(); // the move
      var moved = await byId(e.localId);
      expect(moved.syncState, SyncState.synced);

      sure.deleteOnWeb(moved.serverId!);
      await edit(e.localId, draft(accountId: 'a2', cents: 2000));
      await sync.syncNow();
      moved = await byId(e.localId);
      expect(moved.syncState, SyncState.needsAttention);
      expect(moved.lastError, EntryError.goneOnServer);
    });

    test('a pull while offline with something waiting also downloads when '
        'the retry goes through', () async {
      env.retryDelays = const [Duration(milliseconds: 30)];
      sync = env.newSync(connection);
      await goOffline();
      await saveOnly();
      sure.addWebTransaction(
        accountId: 'a1',
        date: '2026-11-05',
        cents: 100,
        name: 'From the web',
      );
      await sync.syncNow(download: true);
      expect(sure.listCalls, isEmpty);

      goOnline();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(sure.listCalls, hasLength(1));
      expect((await all()).map((e) => e.name), contains('From the web'));
    });

    test('a month with more pages than the app reads is not treated as '
        'complete: nothing is removed', () async {
      final e = await syncedEntry();
      sure.deleteOnWeb(e.serverId!);
      for (var i = 0; i < 22; i++) {
        sure.addWebTransaction(
          accountId: 'a2',
          date: '2026-11-0${1 + i % 9}',
          cents: 100 + i,
          name: 'Many $i',
        );
      }
      sure.forcedListPerPage = 1; // 22 pages, the app reads at most 20
      await sync.syncNow(download: true);
      expect(sure.listCalls, hasLength(20));
      expect(await env.entries.byId(e.localId), isNotNull);
    });
  });

  group('plan 6.5 row 3: synced entries', () {
    test('M5 step 2: edit the amount: one GET to check, one PATCH, synced; '
        'the PATCH holds the full set of fields and the tags, but no account '
        'and no merchant when there is none', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(cents: 2000));
      expect((await byId(e.localId)).syncState, SyncState.pendingUpdate);
      await sync.syncNow();

      expect(sure.getOneCalls, hasLength(1));
      expect(sure.patchCalls, hasLength(1));
      expect(sure.patchedBodies.single, {
        'date': '2026-11-13',
        'amount': '20.00',
        'currency': 'EUR',
        'nature': 'expense',
        'name': 'Bread',
        'category_id': 'c-food',
        'tag_ids': <String>[],
      });
      expect(sure.transactions.single['amount_cents'], 2000);
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(entry.serverVersion!.amountCents, 2000);
      expect(entry.unsyncedSince, isNull);
    });

    test('type expense to income, other category, date and name', () async {
      final e = await syncedEntry();
      await edit(
        e.localId,
        draft(
          type: EntryType.income,
          categoryId: 'c-pay',
          name: 'Salary',
          date: '2026-11-10',
        ),
      );
      await sync.syncNow();
      final tx = sure.transactions.single;
      expect(tx['classification'], 'income');
      expect(tx['category']['id'], 'c-pay');
      expect(tx['name'], 'Salary');
      expect(tx['date'], '2026-11-10');
      expect(sure.patchedBodies.single['nature'], 'income');
    });

    test('merchant and tags set in the web app survive a phone edit', () async {
      final e = await syncedEntry();
      sure
        ..setTag('t1', 'Trip')
        ..setMerchant('m1', 'Test Shop');
      // Set in the web app BEFORE the phone looks: the phone's copy is current.
      sure.editOnWeb(e.serverId!, tagIds: ['t1'], merchantId: 'm1');
      await sync.syncNow(download: true);
      // The form starts from the entry, so the draft carries what it has.
      final seen = await byId(e.localId);
      expect(seen.tagIds, ['t1']);
      expect(seen.merchantId, 'm1');
      await edit(
        e.localId,
        draft(cents: 3000, tagIds: seen.tagIds, merchantId: seen.merchantId),
      );
      await sync.syncNow();
      final tx = sure.transactions.single;
      expect(tx['amount_cents'], 3000);
      expect(tx['merchant']['id'], 'm1');
      expect((tx['tags'] as List).single['id'], 't1');
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test('M5 step 6: moving to another account = check, delete the old '
        'transaction, create a new one with a fresh external_id', () async {
      final e = await syncedEntry();
      final oldServerId = e.serverId!;
      await edit(e.localId, draft(accountId: 'a2'));
      await sync.syncNow();

      expect(sure.patchCalls, isEmpty);
      expect(sure.deleteCalls.single.url.path, endsWith('/$oldServerId'));
      expect(sure.transactionById(oldServerId), isNull);
      final created = sure.createdBodies.last;
      expect(created['account_id'], 'a2');
      expect(created['external_id'], isNot(e.localId));
      expect(sure.transactions.single['account']['id'], 'a2');
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(entry.accountId, 'a2');
      expect(entry.serverId, isNot(oldServerId));
      // Once the server id is known the id of the create is not needed any more
      // (and would look like a move in progress), but the server has it.
      expect(entry.externalId, isNull);
      expect(sure.transactions.single['external_id'], created['external_id']);
    });

    test('M5 step 4: delete = check, DELETE, gone from the phone', () async {
      final e = await syncedEntry();
      expect(await env.entries.requestDelete(e.localId), DeleteOutcome.queued);
      expect((await byId(e.localId)).syncState, SyncState.pendingDelete);
      await sync.syncNow();
      expect(sure.getOneCalls, hasLength(1));
      expect(sure.deleteCalls, hasLength(1));
      expect(sure.transactions, isEmpty);
      expect(await env.entries.byId(e.localId), isNull);
    });

    test('a change whose answer was lost is not sent twice', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(cents: 2222));
      sure.losePatchResponses = 1; // arrives, answer lost
      await sync.syncNow();
      expect(sure.patchCalls, hasLength(1));
      expect((await byId(e.localId)).syncState, SyncState.pendingUpdate);

      await sync.syncNow();
      // The check sees the server already holds the phone's version.
      expect(sure.patchCalls, hasLength(1));
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test(
      'a delete whose answer was lost: the next check finds it gone',
      () async {
        final e = await syncedEntry();
        await env.entries.requestDelete(e.localId);
        sure.loseDeleteResponses = 1;
        await sync.syncNow();
        expect(sure.transactions, isEmpty);
        expect((await byId(e.localId)).syncState, SyncState.pendingDelete);
        await sync.syncNow();
        expect(sure.deleteCalls, hasLength(1));
        expect(await env.entries.byId(e.localId), isNull);
      },
    );
  });

  group('plan 6.5 row 4: edited again before upload', () {
    test('two edits offline are one PATCH', () async {
      final e = await syncedEntry();
      await goOffline();
      await edit(e.localId, draft(cents: 2000));
      await edit(e.localId, draft(cents: 2500, name: 'Rolls'));
      goOnline();
      await sync.syncNow();
      expect(sure.patchCalls, hasLength(1));
      expect(sure.patchedBodies.single['amount'], '25.00');
      expect(sure.patchedBodies.single['name'], 'Rolls');
    });

    test('edit, then delete: becomes a delete, the edit is dropped', () async {
      final e = await syncedEntry();
      await goOffline();
      await edit(e.localId, draft(cents: 2000));
      await env.entries.requestDelete(e.localId);
      expect((await byId(e.localId)).syncState, SyncState.pendingDelete);
      goOnline();
      await sync.syncNow();
      expect(sure.patchCalls, isEmpty);
      expect(sure.deleteCalls, hasLength(1));
      expect(await env.entries.byId(e.localId), isNull);
    });

    test('an edit that undoes itself costs one check and no PATCH', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(cents: 2000));
      await edit(e.localId, draft()); // back to the original
      await sync.syncNow();
      expect(sure.patchCalls, isEmpty);
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });
  });

  group('plan 6.5 row 5: read-only', () {
    test('splits and web transfers are shown but cannot be edited or '
        'deleted', () async {
      final split = sure.addWebTransaction(
        accountId: 'a1',
        date: '2026-11-05',
        cents: 100,
        splitParent: true,
      );
      final transfer = sure.addWebTransaction(
        accountId: 'a1',
        date: '2026-11-06',
        cents: 200,
        transfer: true,
      );
      await sync.syncNow(download: true);
      final rows = await all();
      final splitEntry = rows.firstWhere((e) => e.serverId == split);
      final transferEntry = rows.firstWhere((e) => e.serverId == transfer);
      expect(splitEntry.readOnlyReason, EntryReadOnly.split);
      expect(transferEntry.readOnlyReason, EntryReadOnly.webTransfer);
      for (final e in [splitEntry, transferEntry]) {
        expect(e.canEdit, isFalse);
        expect(
          await env.entries.updateLocal(e.localId, draft()),
          EditOutcome.notEditable,
        );
        expect(
          await env.entries.requestDelete(e.localId),
          DeleteOutcome.notAllowed,
        );
        expect((await byId(e.localId)).syncState, SyncState.synced);
      }
    });
  });

  group(
    'plan 7: before every change or delete the phone looks at the server',
    () {
      test(
        'M5 step 3: changed in the web app and on the phone: nothing is '
        'sent, the entry needs a decision, both versions are known',
        () async {
          final e = await syncedEntry();
          sure.editOnWeb(e.serverId!, cents: 7777);
          await edit(e.localId, draft(name: 'Rolls'));
          await sync.syncNow();

          expect(sure.patchCalls, isEmpty);
          final entry = await byId(e.localId);
          expect(entry.syncState, SyncState.needsAttention);
          expect(entry.lastError, EntryError.conflict);
          expect(entry.name, 'Rolls'); // the phone version
          expect(entry.serverVersion!.amountCents, 7777); // the server version
        },
      );

      test(
        '"Keep server version": the phone takes over what the server has',
        () async {
          final e = await syncedEntry();
          sure.editOnWeb(e.serverId!, cents: 7777);
          await edit(e.localId, draft(name: 'Rolls'));
          await sync.syncNow();

          expect(await env.entries.keepServerVersion(e.localId), isTrue);
          final entry = await byId(e.localId);
          expect(entry.syncState, SyncState.synced);
          expect(entry.amountCents, 7777);
          expect(entry.name, 'Bread');
          await sync.syncNow();
          expect(sure.patchCalls, isEmpty);
        },
      );

      test('"Keep phone version": it is sent, after looking again', () async {
        final e = await syncedEntry();
        sure.editOnWeb(e.serverId!, cents: 7777);
        await edit(e.localId, draft(name: 'Rolls'));
        await sync.syncNow();
        sure.requests.clear();

        expect(await env.entries.keepPhoneVersion(e.localId), isTrue);
        await sync.syncNow();
        expect(sure.getOneCalls, hasLength(1));
        expect(sure.patchCalls, hasLength(1));
        final tx = sure.transactions.single;
        expect(tx['name'], 'Rolls');
        // The phone's version wins (amount 12.50 again).
        expect(tx['amount_cents'], 1250);
        expect((await byId(e.localId)).syncState, SyncState.synced);
      });

      test(
        '"Keep phone version" asks again if the server changed once more',
        () async {
          final e = await syncedEntry();
          sure.editOnWeb(e.serverId!, cents: 7777);
          await edit(e.localId, draft(name: 'Rolls'));
          await sync.syncNow();
          await env.entries.keepPhoneVersion(e.localId);
          sure.editOnWeb(e.serverId!, cents: 8888); // yet another web edit
          await sync.syncNow();
          expect(sure.patchCalls, isEmpty);
          final entry = await byId(e.localId);
          expect(entry.lastError, EntryError.conflict);
          expect(entry.serverVersion!.amountCents, 8888);
        },
      );

      test('"Edit": starting from the server version and saving goes up as a '
          'normal change', () async {
        final e = await syncedEntry();
        sure.editOnWeb(e.serverId!, cents: 7777);
        await edit(e.localId, draft(name: 'Rolls'));
        await sync.syncNow();

        final conflicted = await byId(e.localId);
        final server = conflicted.serverVersion!;
        await edit(
          e.localId,
          draft(
            cents: server.amountCents,
            name: 'Rolls and jam',
            categoryId: server.categoryId!,
          ),
        );
        expect((await byId(e.localId)).syncState, SyncState.pendingUpdate);
        await sync.syncNow();
        final tx = sure.transactions.single;
        expect(tx['amount_cents'], 7777);
        expect(tx['name'], 'Rolls and jam');
        expect((await byId(e.localId)).syncState, SyncState.synced);
      });

      test('a tag changed in the web app counts as a change too (plan 7 lists '
          'tags and merchant)', () async {
        final e = await syncedEntry();
        sure.editOnWeb(e.serverId!, tagIds: ['t1']);
        await edit(e.localId, draft(cents: 2000));
        await sync.syncNow();
        expect(sure.patchCalls, isEmpty);
        expect((await byId(e.localId)).lastError, EntryError.conflict);
      });

      test('M5 step 5: deleted in the web app, then edited on the phone: '
          '"re-create or discard?"', () async {
        final e = await syncedEntry();
        sure.deleteOnWeb(e.serverId!);
        await edit(e.localId, draft(cents: 2000));
        await sync.syncNow();
        expect(sure.patchCalls, isEmpty);
        final entry = await byId(e.localId);
        expect(entry.syncState, SyncState.needsAttention);
        expect(entry.lastError, EntryError.goneOnServer);
      });

      test('re-create: a new transaction with a fresh external_id', () async {
        final e = await syncedEntry();
        sure.deleteOnWeb(e.serverId!);
        await edit(e.localId, draft(cents: 2000));
        await sync.syncNow();

        expect(await env.entries.recreate(e.localId), isTrue);
        await sync.syncNow();
        expect(sure.transactions, hasLength(1));
        expect(sure.transactions.single['amount_cents'], 2000);
        expect(sure.createdBodies.last['external_id'], isNot(e.localId));
        final entry = await byId(e.localId);
        expect(entry.syncState, SyncState.synced);
        expect(entry.serverId, sure.transactions.single['id']);
      });

      test('discard: the entry leaves the phone, nothing is sent', () async {
        final e = await syncedEntry();
        sure.deleteOnWeb(e.serverId!);
        await edit(e.localId, draft(cents: 2000));
        await sync.syncNow();
        sure.requests.clear();

        expect(await env.entries.discard(e.localId), isTrue);
        expect(await env.entries.byId(e.localId), isNull);
        await sync.syncNow();
        expect(sure.requests.where((r) => r.method != 'GET'), isEmpty);
      });

      test('delete on the phone of an entry edited in the web app: nothing is '
          'deleted until the user says so', () async {
        final e = await syncedEntry();
        sure.editOnWeb(e.serverId!, cents: 7777);
        await env.entries.requestDelete(e.localId);
        await sync.syncNow();
        expect(sure.deleteCalls, isEmpty);
        expect(sure.transactions, hasLength(1));
        var entry = await byId(e.localId);
        expect(entry.syncState, SyncState.needsAttention);
        expect(entry.lastError, EntryError.deleteConflict);

        // "Delete anyway".
        expect(
          await env.entries.requestDelete(e.localId),
          DeleteOutcome.queued,
        );
        await sync.syncNow();
        expect(sure.transactions, isEmpty);
        expect(await env.entries.byId(e.localId), isNull);
      });

      test('delete conflict, "keep it": the server version is taken', () async {
        final e = await syncedEntry();
        sure.editOnWeb(e.serverId!, cents: 7777);
        await env.entries.requestDelete(e.localId);
        await sync.syncNow();
        expect(await env.entries.keepServerVersion(e.localId), isTrue);
        final entry = await byId(e.localId);
        expect(entry.syncState, SyncState.synced);
        expect(entry.amountCents, 7777);
        expect(sure.transactions, hasLength(1));
      });

      test('delete of an entry that is already gone is simply done', () async {
        final e = await syncedEntry();
        sure.deleteOnWeb(e.serverId!);
        await env.entries.requestDelete(e.localId);
        await sync.syncNow();
        expect(sure.deleteCalls, isEmpty);
        expect(await env.entries.byId(e.localId), isNull);
      });

      test('a move is checked first: a web edit stops it before anything is '
          'deleted', () async {
        final e = await syncedEntry();
        sure.editOnWeb(e.serverId!, cents: 7777);
        await edit(e.localId, draft(accountId: 'a2'));
        await sync.syncNow();
        expect(sure.deleteCalls, isEmpty);
        expect(sure.transactions, hasLength(1));
        expect((await byId(e.localId)).lastError, EntryError.conflict);
      });
    },
  );

  group('M5 step 7 and plan 6.2 step 3: gone references', () {
    test('a waiting entry whose category was deleted in the web app is held '
        'back; a replacement lets it go', () async {
      await goOffline();
      final e = await saveOnly(d: draft(categoryId: 'c-fun'));
      sure.removeCategory('c-fun');
      goOnline();
      await connection.checkConnection(force: true, refreshLookups: true);
      await sync.syncNow();

      expect(sure.createCalls, isEmpty);
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.categoryGone);

      // "Pick a replacement".
      expect(
        await env.entries.updateLocal(e.localId, draft(categoryId: 'c-food')),
        EditOutcome.saved,
      );
      expect((await byId(e.localId)).syncState, SyncState.pendingCreate);
      await sync.syncNow();
      expect(sure.createdBodies.single['category_id'], 'c-food');
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test('a change whose category was deleted is held back too', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(categoryId: 'c-fun'));
      sure.removeCategory('c-fun');
      await connection.checkConnection(force: true, refreshLookups: true);
      await sync.syncNow();
      expect(sure.patchCalls, isEmpty);
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.categoryGone);

      await edit(e.localId, draft(categoryId: 'c-pay'));
      await sync.syncNow();
      expect(sure.transactions.single['category']['id'], 'c-pay');
    });
  });

  group('plan 6.3 for changes and deletes', () {
    test('offline: the change stays, nothing is lost, it goes later', () async {
      final e = await syncedEntry();
      await goOffline();
      await edit(e.localId, draft(cents: 2000));
      await sync.syncNow();
      final waiting = await byId(e.localId);
      expect(waiting.syncState, SyncState.pendingUpdate);
      expect(waiting.lastError, EntryError.offline);
      expect(sure.patchCalls, isEmpty);

      goOnline();
      await sync.syncNow();
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test('the connection breaks during the check: the change waits, the '
        'run stops', () async {
      final e = await syncedEntry();
      final other = await syncedEntry(d: draft(cents: 500, name: 'Other'));
      await edit(e.localId, draft(cents: 2000));
      await edit(other.localId, draft(cents: 600, name: 'Other'));
      sure.failGetCalls = 1;
      await sync.syncNow();
      expect(sync.lastStop, QueueStop.network);
      expect((await byId(e.localId)).syncState, SyncState.pendingUpdate);
      expect((await byId(other.localId)).syncState, SyncState.pendingUpdate);
      expect(sure.patchCalls, isEmpty);
    });

    test('HTTP 401: stops, keeps everything', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(cents: 2000));
      sure.validKeys.clear();
      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.pendingUpdate);
      expect(entry.amountCents, 2000);
      expect(entry.lastError, isNotNull);
    });

    test('a read-only key: the PATCH is refused with insufficient_scope, the '
        'change stays', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(cents: 2000));
      sure.readOnlyKeys.add(testKey);
      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.pendingUpdate);
      expect(entry.lastError, EntryError.insufficientScope);
      expect(sync.lastStop, QueueStop.forbidden);
    });

    test(
      'HTTP 422: needs attention with Sure\'s code, the entry is kept',
      () async {
        final e = await syncedEntry();
        await edit(e.localId, draft(cents: 2000));
        sure.patchStatus = 422;
        await sync.syncNow();
        final entry = await byId(e.localId);
        expect(entry.syncState, SyncState.needsAttention);
        expect(entry.serverId, isNotNull);
        expect(entry.amountCents, 2000);
        // The user can try again; it goes up as a change.
        expect(await env.entries.retryProblem(e.localId), isTrue);
        await sync.syncNow();
        expect(sure.transactions.single['amount_cents'], 2000);
      },
    );

    test('three server errors in a row stop the change; "try again" goes on '
        'with a change', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(cents: 2000));
      for (var i = 0; i < 3; i++) {
        now = now.add(const Duration(minutes: 1));
        sure.patchStatus = 500;
        await sync.syncNow();
      }
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.serverErrorUpdate);
      expect(entry.amountCents, 2000);

      expect(await env.entries.retryProblem(e.localId), isTrue);
      expect((await byId(e.localId)).syncState, SyncState.pendingUpdate);
      await sync.syncNow();
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test('three server errors while deleting: "try again" resumes the '
        'delete, not a change', () async {
      final e = await syncedEntry();
      await env.entries.requestDelete(e.localId);
      for (var i = 0; i < 3; i++) {
        now = now.add(const Duration(minutes: 1));
        sure.deleteStatus = 500;
        await sync.syncNow();
      }
      expect((await byId(e.localId)).lastError, EntryError.serverErrorDelete);
      await env.entries.retryProblem(e.localId);
      expect((await byId(e.localId)).syncState, SyncState.pendingDelete);
      await sync.syncNow();
      expect(sure.transactions, isEmpty);
    });
  });

  test('nothing about edits, deletes and downloads reaches the log', () async {
    final e = await syncedEntry(
      d: draft(name: 'Secret bakery note', cents: 7777),
    );
    sure.editOnWeb(e.serverId!, cents: 8888);
    await edit(e.localId, draft(name: 'Another secret', cents: 9999));
    await sync.syncNow(download: true); // a conflict
    await env.entries.keepPhoneVersion(e.localId);
    await sync.syncNow();
    await env.entries.requestDelete(e.localId);
    await sync.syncNow();
    final text = logTextWithoutTimes(env.log);
    for (final secret in [
      'Secret bakery',
      'Another secret',
      '77.77',
      '7777',
      '8888',
      '9999',
      testKey,
      'a1',
      'c-food',
      e.serverId!,
      e.localId,
      'sure.example',
    ]) {
      expect(text, isNot(contains(secret)), reason: secret);
    }
    expect(text, contains('/transactions/:id'));
  });

  group('plan 6.2 step 5: the month comes down', () {
    test(
      'new entries from the web app are added, shown as from the server',
      () async {
        final id = sure.addWebTransaction(
          accountId: 'a1',
          date: '2026-11-05',
          cents: 1999,
          name: 'Web shop',
          categoryId: 'c-food',
        );
        await sync.syncNow(download: true);
        final entry = (await all()).single;
        expect(entry.serverId, id);
        expect(entry.origin, 'server');
        expect(entry.syncState, SyncState.synced);
        expect(entry.amountCents, 1999);
        expect(entry.name, 'Web shop');
        expect(entry.categoryId, 'c-food');
        expect(entry.serverVersion, isNotNull);
      },
    );

    test('only the chosen accounts and only the current month are asked '
        'for', () async {
      await env.accounts.setSelected('a2', false);
      await sync.syncNow(download: true);
      final call = sure.listCalls.single;
      expect(call.url.queryParametersAll['account_ids[]'], ['a1']);
      expect(call.url.queryParameters['start_date'], '2026-11-01');
      expect(call.url.queryParameters['end_date'], '2026-11-30');
    });

    test('saving and editing only send; the month is not downloaded', () async {
      final e = await saveOnly();
      await sync.syncNow();
      await edit(e.localId, draft(cents: 2000));
      await sync.syncNow();
      expect(sure.listCalls, isEmpty);
    });

    test('a resume downloads at most once per 60 seconds', () async {
      await sync.appResumed();
      expect(sure.listCalls, hasLength(1));
      now = now.add(const Duration(seconds: 30));
      await sync.appResumed();
      expect(sure.listCalls, hasLength(1));
      now = now.add(const Duration(seconds: 40));
      await sync.appResumed();
      expect(sure.listCalls, hasLength(2));
      // Pull down always downloads.
      await sync.refresh();
      expect(sure.listCalls, hasLength(3));
    });

    test('an entry the phone has not changed is overwritten by the server '
        'version', () async {
      final e = await syncedEntry();
      sure.editOnWeb(e.serverId!, cents: 4242, name: 'Edited on the web');
      await sync.syncNow(download: true);
      final entry = await byId(e.localId);
      expect(entry.amountCents, 4242);
      expect(entry.name, 'Edited on the web');
      expect(entry.syncState, SyncState.synced);
      expect(entry.serverVersion!.amountCents, 4242);
    });

    test('an entry with a change of the phone keeps the phone version, and '
        'the stored base is still the one the change was made on', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(name: 'Rolls'));
      sure.editOnWeb(e.serverId!, cents: 4242);
      final report = await env.entries.mergeServerTransactions(
        [onServer(e.serverId!)],
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      expect(report.total, 0);
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.pendingUpdate);
      expect(entry.name, 'Rolls');
      expect(entry.amountCents, 1250);
      expect(entry.serverVersion!.amountCents, 1250);
    });

    test('an entry that vanished from the server (and was not changed on the '
        'phone) is removed', () async {
      final e = await syncedEntry();
      sure.deleteOnWeb(e.serverId!);
      await sync.syncNow(download: true);
      expect(await env.entries.byId(e.localId), isNull);
    });

    test('an entry with a change of the phone is not removed when it '
        'vanished', () async {
      final e = await syncedEntry();
      await edit(e.localId, draft(cents: 2000));
      sure.deleteOnWeb(e.serverId!);
      await env.entries.mergeServerTransactions(
        const [],
        accountIds: {'a1', 'a2'},
        period: _november,
        complete: true,
      );
      expect(await env.entries.byId(e.localId), isNotNull);
      // The check before the upload then asks "re-create or discard?".
      await sync.syncNow();
      expect((await byId(e.localId)).lastError, EntryError.goneOnServer);
    });

    test('a list that was not read completely deletes nothing', () async {
      final e = await syncedEntry();
      sure.deleteOnWeb(e.serverId!);
      sure.addUnreadableToList = true;
      await sync.syncNow(download: true);
      expect(await env.entries.byId(e.localId), isNotNull);
    });

    test('a failing download changes nothing and the entries stay', () async {
      final e = await syncedEntry();
      sure.deleteOnWeb(e.serverId!);
      sure.listStatus = 500;
      await sync.syncNow(download: true);
      expect(await env.entries.byId(e.localId), isNotNull);
      expect(sync.lastDownloadStop, isNotNull);
      sure.listStatus = null;
      await sync.syncNow(download: true);
      expect(await env.entries.byId(e.localId), isNull);
      expect(sync.lastDownloadStop, isNull);
    });

    test(
      'entries outside the month are not taken for deleted on the server',
      () async {
        final e = await syncedEntry(d: draft(date: '2026-10-20'));
        sure.deleteOnWeb(e.serverId!);
        // The month's list does not hold it, and that proves nothing about it.
        await env.entries.mergeServerTransactions(
          const [],
          accountIds: {'a1'},
          period: _november,
          complete: true,
        );
        expect(await env.entries.byId(e.localId), isNotNull);
      },
    );

    test('an entry the phone sent but never saw confirmed is found by its '
        'external_id and not added twice', () async {
      final e = await saveOnly();
      // The server has it (the answer was lost) and the phone never knew.
      final id = sure.addWebTransaction(
        accountId: 'a1',
        date: '2026-11-13',
        cents: 1250,
        name: 'Bread',
        categoryId: 'c-food',
        externalId: e.localId,
        source: 'sure_companion',
      );
      await env.entries.markUnknown(e.localId, 'timeout');
      final report = await env.entries.mergeServerTransactions(
        [onServer(id)],
        accountIds: {'a1'},
        period: _november,
        complete: true,
      );
      expect(report.linked, 1);
      expect(report.added, 0);
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(entry.serverId, id);
      expect((await all()), hasLength(1));
    });

    test(
      'the download does not run when the upload hit a key problem',
      () async {
        final e = await saveOnly();
        sure.validKeys.clear();
        await sync.syncNow(download: true);
        expect(sure.listCalls, isEmpty);
        expect((await byId(e.localId)).syncState, SyncState.pendingCreate);
      },
    );
  });
}

const _november = DatePeriod('2026-11-01', '2026-11-30');
