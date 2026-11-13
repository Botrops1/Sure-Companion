// M4: the offline queue, with a fake server (not a real Sure). One test (or
// more) for every rule in plan 6.4 that applies to creating entries, and for
// every row of the table in plan 6.3.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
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
      ..setCategory('c-pay', 'Salary');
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
  }) => EntryDraft(
    type: type,
    accountId: accountId,
    currency: 'EUR',
    amountCents: cents,
    date: '2026-11-13',
    categoryId: categoryId,
    name: name,
  );

  /// Saved on the phone only (as if the phone had been offline).
  Future<Entry> saveOnly({
    String accountId = 'a1',
    int cents = 1250,
    String categoryId = 'c-food',
  }) async {
    now = now.add(const Duration(seconds: 1));
    return env.entries.createLocal(
      draft(accountId: accountId, cents: cents, categoryId: categoryId),
    );
  }

  Future<Entry> byId(String id) async => (await env.entries.byId(id))!;

  Future<void> goOffline() async {
    sure.upHosts.clear();
    await connection.checkConnection(force: true);
    expect(connection.phase, ConnectionPhase.offline);
  }

  void goOnline() => sure.upHosts.add('sure.example.ts.net');

  group('M4 step 1 to 3: offline entries arrive once, in order', () {
    test('three entries saved offline stay waiting, then all arrive once, '
        'oldest first, each with its own external_id', () async {
      await goOffline();
      final a = await saveOnly(cents: 100);
      final b = await saveOnly(cents: 200);
      final c = await saveOnly(cents: 300);
      await sync.syncNow();

      // Nothing was sent, nothing is lost, and the reason is written down.
      expect(sure.createCalls, isEmpty);
      for (final id in [a.localId, b.localId, c.localId]) {
        final e = await byId(id);
        expect(e.syncState, SyncState.pendingCreate);
        expect(e.attempt, SendAttempt.none);
        expect(e.lastError, EntryError.offline);
        expect(e.unsyncedSince, isNotNull);
      }

      goOnline();
      await sync.syncNow();
      expect(sure.createdBodies.map((b) => b['external_id']), [
        a.localId,
        b.localId,
        c.localId,
      ]);
      expect(sure.createdBodies.map((b) => b['amount']), [
        '1.00',
        '2.00',
        '3.00',
      ]);
      expect(sure.transactions, hasLength(3));
      for (final id in [a.localId, b.localId, c.localId]) {
        final e = await byId(id);
        expect(e.syncState, SyncState.synced);
        expect(e.lastError, isNull);
        expect(e.unsyncedSince, isNull);
      }
      expect(await env.entries.countNotSynced(), 0);
    });

    test('closing and reopening the app loses nothing (new controllers, same '
        'database), and the waiting entries then arrive once', () async {
      await goOffline();
      final ids = [
        (await saveOnly(cents: 100)).localId,
        (await saveOnly(cents: 200)).localId,
        (await saveOnly(cents: 300)).localId,
      ];
      await sync.syncNow();
      sync.dispose();

      // "Force-close": everything in memory is gone, the database stays.
      goOnline();
      await startApp();
      expect(await env.entries.countNotSynced(), 3);
      await sync.syncNow();
      expect(sure.createdBodies.map((b) => b['external_id']), ids);
      expect(sure.transactions, hasLength(3));
    });

    test('calling it again when everything is sent sends nothing', () async {
      await saveOnly();
      await sync.syncNow();
      sure.requests.clear();
      await sync.syncNow();
      await sync.syncNow();
      expect(sure.requests, isEmpty, reason: 'not even a connection check');
    });
  });

  group('plan 6.4 rule 1 and 2: saved first, external_id always', () {
    test(
      'every create carries external_id = local id and the source',
      () async {
        final e = await saveOnly();
        await sync.syncNow();
        final body = sure.createdBodies.single;
        expect(body['external_id'], e.localId);
        expect(body['source'], 'sure_companion');
        expect(body['currency'], 'EUR');
        expect(body['nature'], 'expense');
      },
    );

    test('an entry that is saved is in the database before any request '
        'is made', () async {
      final gate = sure.gateCreate = Completer<void>();
      final saved = await env.newEntries(connection).save(draft());
      for (var i = 0; i < 50 && sure.createCalls.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final e = await byId(saved.localId);
      expect(e.syncState, SyncState.pendingCreate);
      expect(e.attempt, SendAttempt.inFlight);
      gate.complete();
      await saved.sending;
    });
  });

  group('M4 step 5: a lost answer never makes a duplicate', () {
    test('the server got it, the answer was lost: the repeat finds the same '
        'transaction', () async {
      sure.loseCreateResponses = 1;
      final e = await saveOnly();
      await sync.syncNow();
      expect(sure.transactions, hasLength(1), reason: 'it did arrive');
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.pendingCreate);
      expect(entry.attempt, SendAttempt.unknown);
      expect(entry.lastError, EntryError.network);

      goOnline();
      await sync.syncNow();
      entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(sure.transactions, hasLength(1), reason: 'still exactly one');
      expect(sure.createCalls, hasLength(2));
      expect(sure.createdBodies.map((b) => b['external_id']).toSet(), {
        e.localId,
      });
      expect(entry.serverId, sure.transactions.single['id']);
    });

    test('the app was killed with a request on its way: the entry is treated '
        'as unclear and repeated with the same id (server had it)', () async {
      sure.loseCreateResponses = 1;
      final e = await saveOnly();
      await sync.syncNow(); // the server has it, the phone does not know
      // Kill the app at the worst moment: the state says "in flight".
      final db = await env.holder.get();
      await db.customStatement(
        "UPDATE entries SET attempt = 'in_flight' "
        "WHERE local_id = '${e.localId}'",
      );
      sync.dispose();
      await startApp();

      await sync.syncNow();
      expect(sure.transactions, hasLength(1));
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test('the app was killed before the request left: sent normally, still '
        'once', () async {
      final e = await saveOnly();
      await env.entries.markInFlight(e.localId, 'a1');
      sync.dispose();
      await startApp();
      await sync.syncNow();
      expect(sure.transactions, hasLength(1));
      expect(sure.createCalls, hasLength(1));
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test('an entry left "in flight" becomes "unclear" at the start of a run, '
        'with its account locked', () async {
      final e = await saveOnly();
      await env.entries.markInFlight(e.localId, 'a1');
      expect(await env.entries.resolveStaleInFlight(), 1);
      final entry = await byId(e.localId);
      expect(entry.attempt, SendAttempt.unknown);
      expect(entry.attemptedAccountId, 'a1');
    });
  });

  group('plan 6.4 rule 3: an unclear send locks its account', () {
    test('a retry goes to the account of the unclear attempt; once the server '
        'confirms, the account change is applied as delete + create with a '
        'fresh external_id', () async {
      sure.failCreateCalls = 1;
      final e = await saveOnly();
      await sync.syncNow();
      expect((await byId(e.localId)).attempt, SendAttempt.unknown);
      // The account was changed on the phone meanwhile.
      final db = await env.holder.get();
      await db.customStatement(
        "UPDATE entries SET account_id = 'a2' WHERE local_id = '${e.localId}'",
      );
      goOnline();
      await sync.syncNow();
      // 1) the lost first try, 2) the retry: still to a1 with the same id,
      // 3) after the confirmation the new create in a2 with a fresh id.
      expect(sure.createdBodies.map((b) => b['account_id']), [
        'a1',
        'a1',
        'a2',
      ]);
      expect(sure.createdBodies[1]['external_id'], e.localId);
      expect(sure.createdBodies[2]['external_id'], isNot(e.localId));
      // The old one on a1 is deleted, so nothing is left there.
      expect(sure.deleteCalls, hasLength(1));
      expect(
        sure.transactions.where((t) => t['account']['id'] == 'a1'),
        isEmpty,
      );
      expect(sure.transactions.single['account']['id'], 'a2');
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(entry.accountId, 'a2');
      expect(entry.externalId, isNull, reason: 'known on the server now');
      expect(
        sure.transactions.single['external_id'],
        sure.createdBodies[2]['external_id'],
      );
      expect(entry.serverId, sure.transactions.single['id']);
    });

    test('a clear refusal of the retry does not clear the lock', () async {
      sure.failCreateCalls = 1;
      final e = await saveOnly();
      await sync.syncNow(); // unclear
      // The check passed seconds ago; now the create is clearly refused (403).
      sure.readOnlyKeys.add(testKey);
      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.pendingCreate);
      expect(entry.lastError, 'insufficient_scope');
      expect(
        entry.attempt,
        SendAttempt.unknown,
        reason: 'the first request may still have arrived',
      );
      expect(entry.attemptedAccountId, 'a1');
    });
  });

  group('plan 6.3: what happens for each answer', () {
    test('no connection in the middle: the run stops, the rest is untouched, '
        'the first is unclear', () async {
      final a = await saveOnly(cents: 100);
      final b = await saveOnly(cents: 200);
      final c = await saveOnly(cents: 300);
      sure.failCreateCalls = 1;
      await sync.syncNow();
      expect(sure.createCalls, hasLength(1), reason: 'no use asking again');
      final first = await byId(a.localId);
      expect(first.attempt, SendAttempt.unknown);
      expect(first.lastError, EntryError.network);
      for (final id in [b.localId, c.localId]) {
        final e = await byId(id);
        expect(e.syncState, SyncState.pendingCreate);
        expect(e.attempt, SendAttempt.none, reason: 'nothing was sent');
        expect(e.lastError, EntryError.offline);
      }
      expect(sync.lastStop, QueueStop.network);
    });

    test('HTTP 5xx on one account does not stop the others; three in a row '
        'stop that entry (needs attention) but keep it unclear', () async {
      sure.unwritableAccounts.add('a1');
      final bad = await saveOnly(accountId: 'a1');
      final good = await saveOnly(accountId: 'a2');
      final more = await saveOnly(accountId: 'a1', cents: 500);

      await sync.syncNow();
      var e = await byId(bad.localId);
      expect(e.syncState, SyncState.pendingCreate);
      expect(e.attempt, SendAttempt.unknown);
      expect(e.lastError, EntryError.serverError);
      expect(e.attemptCount, 1);
      expect((await byId(good.localId)).syncState, SyncState.synced);
      expect(
        (await byId(more.localId)).attemptCount,
        0,
        reason: 'the second entry of the failing account was not tried',
      );

      await sync.syncNow();
      expect((await byId(bad.localId)).attemptCount, 2);
      await sync.syncNow();
      e = await byId(bad.localId);
      expect(e.syncState, SyncState.needsAttention);
      expect(e.lastError, EntryError.serverError);
      expect(e.attempt, SendAttempt.unknown, reason: 'it may exist: locked');
      expect(e.attemptCount, 3);

      // Not sent again by itself.
      sure.requests.clear();
      await sync.syncNow();
      expect(
        sure.createdBodies.where((b) => b['external_id'] == bad.localId),
        isEmpty,
      );

      // The user fixes the sharing in Sure and taps "try again".
      sure.unwritableAccounts.clear();
      expect(await env.entries.retryProblem(bad.localId), isTrue);
      var again = await byId(bad.localId);
      expect(again.syncState, SyncState.pendingCreate);
      expect(again.attemptCount, 0);
      expect(again.attempt, SendAttempt.unknown);
      await sync.syncNow();
      expect((await byId(bad.localId)).syncState, SyncState.synced);
      expect(
        sure.transactions.where((t) => t['external_id'] == bad.localId),
        hasLength(1),
      );
    });

    test('server errors more than a day apart are not "in a row"', () async {
      sure.unwritableAccounts.add('a1');
      final e = await saveOnly();
      await sync.syncNow();
      await sync.syncNow();
      expect((await byId(e.localId)).attemptCount, 2);
      now = now.add(const Duration(hours: 25));
      await sync.syncNow();
      final after = await byId(e.localId);
      expect(after.attemptCount, 1, reason: 'counted from the start again');
      expect(after.syncState, SyncState.pendingCreate);
    });

    test('network failures are never counted: being offline is no reason to '
        'give up', () async {
      final e = await saveOnly();
      for (var i = 0; i < 5; i++) {
        sure.failCreateCalls = 1;
        await sync.syncNow();
      }
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.pendingCreate);
      expect(entry.attemptCount, 0);
    });

    test('a different result in between starts the server-error count '
        'again ("in a row")', () async {
      sure.unwritableAccounts.add('a1');
      final e = await saveOnly();
      await sync.syncNow();
      await sync.syncNow();
      expect((await byId(e.localId)).attemptCount, 2);
      await goOffline();
      await sync.syncNow(); // "not sent: offline" in between
      goOnline();
      await sync.syncNow();
      final after = await byId(e.localId);
      expect(after.attemptCount, 1);
      expect(after.syncState, SyncState.pendingCreate);
    });

    test('HTTP 401: the run stops, every entry stays, the key problem is '
        'shown, and an unclear send stays unclear', () async {
      sure.failCreateCalls = 1;
      final a = await saveOnly(cents: 100);
      final b = await saveOnly(cents: 200);
      await sync.syncNow(); // a is unclear now
      sure.validKeys.clear(); // the key is revoked after the last check
      sure.requests.clear();
      await sync.syncNow();
      expect(sure.createCalls, hasLength(1));
      final first = await byId(a.localId);
      expect(first.syncState, SyncState.pendingCreate);
      expect(first.lastError, EntryError.unauthorized);
      expect(first.attempt, SendAttempt.unknown);
      final second = await byId(b.localId);
      expect(second.syncState, SyncState.pendingCreate);
      expect(connection.phase, ConnectionPhase.keyRejected);
      expect(await env.entries.countNotSynced(), 2);
    });

    test('HTTP 403 insufficient_scope: the run stops, entries stay', () async {
      sure.readOnlyKeys.add(testKey);
      final a = await saveOnly(cents: 100);
      final b = await saveOnly(cents: 200);
      await sync.syncNow();
      expect(sure.createCalls, hasLength(1));
      expect((await byId(a.localId)).lastError, 'insufficient_scope');
      expect((await byId(b.localId)).syncState, SyncState.pendingCreate);
      expect(sync.lastStop, QueueStop.forbidden);
    });

    test('HTTP 422: that entry needs attention, the others are still '
        'sent', () async {
      sure.removeCategory('c-food'); // deleted on the server, phone not told
      final bad = await saveOnly(categoryId: 'c-food');
      final good = await saveOnly(categoryId: 'c-pay', cents: 700);
      final alsoGood = await saveOnly(categoryId: 'c-pay', cents: 800);
      await sync.syncNow();
      final e = await byId(bad.localId);
      expect(e.syncState, SyncState.needsAttention);
      expect(e.lastError, 'validation_failed');
      expect(e.attempt, SendAttempt.none);
      expect((await byId(good.localId)).syncState, SyncState.synced);
      expect((await byId(alsoGood.localId)).syncState, SyncState.synced);
      expect(e.amountCents, 1250, reason: 'nothing is dropped');
    });

    test('HTTP 422 on a retry keeps an earlier unclear send unclear', () async {
      sure.failCreateCalls = 1;
      final e = await saveOnly();
      await sync.syncNow();
      expect((await byId(e.localId)).attempt, SendAttempt.unknown);
      sure.removeCategory('c-food'); // now Sure refuses it
      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, 'validation_failed');
      expect(entry.attempt, SendAttempt.unknown, reason: 'still locked');
      expect(entry.attemptedAccountId, 'a1');
    });

    test('a read-only key is "insufficient_scope", any other 403 is '
        '"forbidden"; both blame the key', () async {
      sure.readOnlyKeys.add(testKey);
      final e = await saveOnly();
      await sync.syncNow();
      expect((await byId(e.localId)).lastError, 'insufficient_scope');
      expect(EntryError.isKeyProblem('insufficient_scope'), isTrue);
      expect(EntryError.isKeyProblem('forbidden'), isTrue);
    });

    test('HTTP 429: the run stops, the entries wait', () async {
      sure.createStatus = 429;
      final a = await saveOnly(cents: 100);
      final b = await saveOnly(cents: 200);
      await sync.syncNow();
      expect(sure.createCalls, hasLength(1));
      expect((await byId(a.localId)).lastError, EntryError.rateLimited);
      expect((await byId(b.localId)).syncState, SyncState.pendingCreate);
      expect(sync.lastStop, QueueStop.rateLimited);
    });

    test('a retry that comes back different needs attention and never counts '
        'as sent', () async {
      sure.loseCreateResponses = 1;
      final e = await saveOnly();
      await sync.syncNow();
      sure.transactions.single['amount_cents'] = 9999; // edited in the web app
      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.differsFromServer);
      expect(sure.transactions, hasLength(1));
    });
  });

  group('plan 6.2 step 3: gone accounts and categories are not sent', () {
    test('an account that the server stopped listing: not sent, needs '
        'attention, the others go on', () async {
      final onGone = await saveOnly(accountId: 'a1');
      final other = await saveOnly(accountId: 'a2', cents: 300);
      sure.removeAccount('a1');
      await connection.checkConnection(force: true);
      sure.requests.clear();
      await sync.syncNow();
      final e = await byId(onGone.localId);
      expect(e.syncState, SyncState.needsAttention);
      expect(e.lastError, EntryError.accountGone);
      expect(
        sure.createdBodies.where((b) => b['external_id'] == onGone.localId),
        isEmpty,
      );
      expect((await byId(other.localId)).syncState, SyncState.synced);
    });

    test('a category that the server stopped listing: not sent', () async {
      final e = await saveOnly(categoryId: 'c-food');
      sure.removeCategory('c-food');
      await connection.checkConnection(force: true, refreshLookups: true);
      sure.requests.clear();
      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.categoryGone);
      expect(sure.createCalls, isEmpty);
    });

    test(
      'a renamed account or category is no problem (ids are stored)',
      () async {
        final e = await saveOnly();
        sure.setAccount('a1', 'Renamed Wallet', cents: 10000);
        sure.setCategory('c-food', 'Renamed Food');
        await connection.checkConnection(force: true, refreshLookups: true);
        await sync.syncNow();
        expect((await byId(e.localId)).syncState, SyncState.synced);
      },
    );

    test(
      'an entry that was unclear stays locked when it is held back',
      () async {
        sure.failCreateCalls = 1;
        final e = await saveOnly();
        await sync.syncNow();
        sure.removeAccount('a1');
        await connection.checkConnection(force: true);
        await sync.syncNow();
        final entry = await byId(e.localId);
        expect(entry.syncState, SyncState.needsAttention);
        expect(entry.attempt, SendAttempt.unknown);
      },
    );

    test('after a confirmed switch to another Sure family, entries of the old '
        'family are never sent there (plan 6.4 rule 7)', () async {
      final e = await saveOnly();
      // Another server answers at the address: other family, other ids.
      sure.family = '99999999-2222-3333-4444-555555555555';
      sure.validKeys.add(otherKey);
      sure.accounts.clear();
      sure.categories.clear();
      sure
        ..setAccount('b1', 'Other Wallet')
        ..setCategory('c-other', 'Other');
      expect(
        await connection.submitKey(otherKey),
        KeySubmitResult.needsFamilyConfirmation,
      );
      expect(
        await connection.submitKey(otherKey, allowFamilyChange: true),
        KeySubmitResult.success,
      );
      sure.requests.clear();
      await sync.syncNow();
      expect(sure.createCalls, isEmpty);
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.accountGone);
      expect(entry.amountCents, 1250, reason: 'kept, not deleted');
    });

    test('the wrong family at the address: nothing is sent at all', () async {
      final e = await saveOnly();
      sure.family = '99999999-2222-3333-4444-555555555555';
      now = now.add(const Duration(minutes: 5));
      sure.requests.clear();
      await sync.syncNow();
      expect(sure.createCalls, isEmpty);
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.pendingCreate);
      expect(entry.lastError, EntryError.wrongFamily);
    });
  });

  group('plan 6.4 rule 6 and 5: nothing is dropped', () {
    test(
      'after every kind of trouble, every saved entry is still there',
      () async {
        sure.unwritableAccounts.add('a2');
        sure.removeCategory('c-pay');
        final ids = <String>[
          (await saveOnly(accountId: 'a1')).localId, // fine
          (await saveOnly(accountId: 'a2')).localId, // 500
          (await saveOnly(categoryId: 'c-pay')).localId, // 422
        ];
        for (var i = 0; i < 4; i++) {
          await sync.syncNow();
        }
        final db = await env.holder.get();
        final rows = await db.select(db.entriesTable).get();
        expect(rows.map((r) => r.localId).toSet(), ids.toSet());
      },
    );
  });

  group('one run at a time (plan 6.1)', () {
    test('two triggers at once send each entry once', () async {
      await saveOnly(cents: 100);
      await saveOnly(cents: 200);
      await Future.wait([sync.syncNow(), sync.syncNow(), sync.syncNow()]);
      expect(sure.createCalls, hasLength(2));
      expect(sure.transactions, hasLength(2));
    });

    test('an entry saved while a run is busy is sent by the same series of '
        'runs ("run again when done")', () async {
      final gate = sure.gateCreate = Completer<void>();
      final first = await saveOnly(cents: 100);
      final running = sync.syncNow();
      for (var i = 0; i < 100 && sure.createCalls.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(sure.createCalls, hasLength(1));
      expect(sync.isSyncing, isTrue);

      final second = await saveOnly(cents: 200);
      final again = sync.syncNow();
      gate.complete();
      await Future.wait([running, again]);

      expect(sure.createCalls, hasLength(2));
      expect((await byId(first.localId)).syncState, SyncState.synced);
      expect((await byId(second.localId)).syncState, SyncState.synced);
      expect(sync.isSyncing, isFalse);
    });
  });

  group('retries in the same session (plan 6.3)', () {
    int probes() =>
        sure.requests.where((r) => r.url.path.endsWith('/up')).length;

    test('offline: tried again after each delay, then it waits for the next '
        'trigger', () async {
      env.retryDelays = const [
        Duration(milliseconds: 30),
        Duration(milliseconds: 60),
      ];
      sync.dispose();
      sync = env.newSync(connection);
      await goOffline();
      await saveOnly();
      sure.requests.clear();

      await sync.syncNow();
      final afterFirst = probes();
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final afterRetries = probes();
      expect(
        afterRetries - afterFirst,
        2,
        reason: 'one try per delay, no more',
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(probes(), afterRetries, reason: 'it now waits for a trigger');
    });

    test('the server comes back before a retry: the entry is sent by '
        'itself', () async {
      env.retryDelays = const [Duration(milliseconds: 30)];
      sync.dispose();
      sync = env.newSync(connection);
      await goOffline();
      final e = await saveOnly();
      await sync.syncNow();
      expect((await byId(e.localId)).syncState, SyncState.pendingCreate);
      goOnline();
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if ((await byId(e.localId)).syncState == SyncState.synced) break;
      }
      expect((await byId(e.localId)).syncState, SyncState.synced);
      expect(sure.transactions, hasLength(1));
    });

    test('a connection that breaks during the send is retried too', () async {
      env.retryDelays = const [Duration(milliseconds: 30)];
      sync.dispose();
      sync = env.newSync(connection);
      final e = await saveOnly();
      sure.failCreateCalls = 1;
      await sync.syncNow();
      expect((await byId(e.localId)).attempt, SendAttempt.unknown);
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if ((await byId(e.localId)).syncState == SyncState.synced) break;
      }
      expect((await byId(e.localId)).syncState, SyncState.synced);
      expect(sure.transactions, hasLength(1));
    });

    test('going to the background cancels the waiting', () async {
      env.retryDelays = const [Duration(milliseconds: 40)];
      sync.dispose();
      sync = env.newSync(connection);
      await goOffline();
      await saveOnly();
      await sync.syncNow();
      sync.appPaused();
      sure.requests.clear();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(sure.requests, isEmpty);
    });

    test(
      'coming back asks again, even after the retries were used up',
      () async {
        env.retryDelays = const [];
        sync.dispose();
        sync = env.newSync(connection);
        await goOffline();
        final e = await saveOnly();
        await sync.syncNow();
        goOnline();
        now = now.add(const Duration(minutes: 2)); // past the 60 s throttle
        await sync.appResumed();
        expect((await byId(e.localId)).syncState, SyncState.synced);
      },
    );

    test(
      'a server error is not retried by the timer (only at the next '
      'trigger), so three quick retries cannot use up its three tries',
      () async {
        env.retryDelays = const [Duration(milliseconds: 20)];
        sync.dispose();
        sync = env.newSync(connection);
        sure.unwritableAccounts.add('a1');
        final e = await saveOnly();
        await sync.syncNow();
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect((await byId(e.localId)).attemptCount, 1);
      },
    );
  });

  group('the unsynced timer and the numbers on the home screen', () {
    test('unsynced_since is when the entry was saved, and survives failed '
        'tries', () async {
      final saved = now.add(const Duration(seconds: 1));
      final e = await saveOnly();
      expect(e.unsyncedSince!.toUtc(), saved);
      now = now.add(const Duration(hours: 2));
      await goOffline();
      await sync.syncNow();
      expect((await byId(e.localId)).unsyncedSince!.toUtc(), saved);
    });

    test('what is waiting per account is signed and separate from the '
        'server balance', () async {
      await saveOnly(accountId: 'a1', cents: 1250);
      await saveOnly(accountId: 'a1', cents: 1100);
      await env.entries.createLocal(
        draft(accountId: 'a2', type: EntryType.income, cents: 5000),
      );
      final sums = await env.entries.waitingCentsByAccount();
      expect(sums, {'a1': -2350, 'a2': 5000});
      final accounts = await env.accounts.loadAll();
      expect(
        accounts.firstWhere((a) => a.id == 'a1').balanceCents,
        10000,
        reason: 'the server balance is not changed by waiting entries',
      );
    });

    test(
      'once an entry is on the server it no longer counts as waiting',
      () async {
        await saveOnly();
        await sync.syncNow();
        expect(await env.entries.waitingCentsByAccount(), isEmpty);
      },
    );
  });

  test('nothing about the queue reaches the log', () async {
    sure.failCreateCalls = 1;
    await env.entries.createLocal(
      draft(name: 'Secret bakery note', cents: 7777),
    );
    await saveOnly(cents: 7777);
    await sync.syncNow();
    await sync.syncNow();
    final text = logTextWithoutTimes(env.log);
    for (final secret in [
      'Secret bakery',
      '77.77',
      '7777',
      testKey,
      'a1',
      'c-food',
      'sure.example',
    ]) {
      expect(text, isNot(contains(secret)), reason: secret);
    }
    expect(text, contains('syncStart'));
    expect(text, contains('syncDone'));
  });
}
