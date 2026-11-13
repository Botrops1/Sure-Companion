// M3: save an entry on the phone first, then send it (plan 6.4 rules 1 and 2,
// 6.3 for the answers). Tested with a fake server, not with a real Sure.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/entries_controller.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';
import '../support/log_text.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;
  late ConnectionController connection;
  late EntriesController entries;
  late DateTime now;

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
    connection = env.newConnection();
    await connection.load();
    await connection.addAddress('https://sure.example.ts.net');
    expect(await connection.submitKey(testKey), KeySubmitResult.success);
    entries = env.newEntries(connection);
    await entries.load();
    sure.requests.clear();
  });
  tearDown(() async {
    // Let the controller's reloads (they follow every database change) and a
    // pending balance refresh finish before the database is closed.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    entries.dispose();
    await env.dispose();
  });

  EntryDraft draft({
    EntryType type = EntryType.expense,
    String accountId = 'a1',
    int cents = 1250,
    String date = '2026-11-13',
    String categoryId = 'c-food',
    String name = 'Bread',
  }) => EntryDraft(
    type: type,
    accountId: accountId,
    currency: 'EUR',
    amountCents: cents,
    date: date,
    categoryId: categoryId,
    name: name,
  );

  Future<Entry> only() async => (await env.entries.loadNotSynced()).single;
  Future<Entry> byId(String id) async => (await env.entries.byId(id))!;

  group('saving', () {
    test('the entry is in the database as soon as save() returns, before the '
        'server has answered', () async {
      final gate = sure.gateCreate = Completer<void>();
      final saved = await entries.save(draft());

      // The server has not answered yet (the create is held back) ...
      var finished = false;
      unawaited(saved.sending.then((_) => finished = true));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(finished, isFalse);
      // ... and the entry already is on the phone, waiting.
      final entry = await byId(saved.localId);
      expect(entry.syncState, SyncState.pendingCreate);
      expect(entry.attempt, SendAttempt.inFlight);
      expect(entry.amountCents, 1250);
      await entries.load();
      expect(entries.notSyncedCount, 1);

      gate.complete();
      final report = await saved.sending;
      expect(report.result, SendResult.sent);
      expect((await byId(saved.localId)).syncState, SyncState.synced);
    });

    test('the account is remembered as the last used one', () async {
      expect(entries.lastUsedAccountId, isNull);
      await (await entries.save(draft(accountId: 'a2'))).sending;
      await entries.load();
      expect(entries.lastUsedAccountId, 'a2');
    });
  });

  group('a successful send', () {
    test(
      'expense: one POST with external_id = the local id, then synced',
      () async {
        final saved = await entries.save(draft());
        final report = await saved.sending;
        expect(report.result, SendResult.sent);

        final body = sure.createdBodies.single;
        expect(body['external_id'], saved.localId);
        expect(body['source'], 'sure_companion');
        expect(body['account_id'], 'a1');
        expect(body['amount'], '12.50');
        expect(body['currency'], 'EUR');
        expect(body['nature'], 'expense');
        expect(body['name'], 'Bread');
        expect(body['category_id'], 'c-food');
        expect(body['date'], '2026-11-13');

        final entry = await byId(saved.localId);
        expect(entry.syncState, SyncState.synced);
        expect(entry.attempt, SendAttempt.none);
        expect(entry.serverId, startsWith('tx-'));
        expect(entry.lastError, isNull);
        expect(entry.unsyncedSince, isNull);
        final snapshot =
            jsonDecode(entry.baseSnapshot!) as Map<String, dynamic>;
        expect(snapshot['amount_cents'], 1250);
        expect(snapshot['type'], 'expense');
        await entries.load();
        expect(entries.notSyncedCount, 0);
      },
    );

    test('the server shows it as an expense of 12,50', () async {
      await (await entries.save(draft())).sending;
      final tx = sure.transactions.single;
      expect(tx['classification'], 'expense');
      expect(tx['amount_cents'], 1250);
      expect(tx['category']['id'], 'c-food');
    });

    test('income is sent as income with a positive amount', () async {
      final saved = await entries.save(
        draft(type: EntryType.income, categoryId: 'c-pay', cents: 250000),
      );
      expect((await saved.sending).result, SendResult.sent);
      expect(sure.createdBodies.single['nature'], 'income');
      expect(sure.createdBodies.single['amount'], '2500.00');
      expect(sure.transactions.single['classification'], 'income');
    });

    test('yesterday and next week are sent as typed', () async {
      for (final date in ['2026-11-12', '2026-11-20']) {
        final saved = await entries.save(draft(date: date));
        expect((await saved.sending).result, SendResult.sent);
      }
      expect(sure.createdBodies.map((b) => b['date']), [
        '2026-11-12',
        '2026-11-20',
      ]);
    });

    test(
      'the account balance on the phone is read again after a moment',
      () async {
        await entries.save(draft());
        final saved = (await env.entries.loadNotSynced()).single;
        expect(saved.localId, isNotEmpty);
        // Wait for the send and the delayed refresh.
        for (var i = 0; i < 50; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          final a1 = (await env.accounts.loadAll()).firstWhere(
            (a) => a.id == 'a1',
          );
          if (a1.balanceCents != 10000) break;
        }
        final a1 = (await env.accounts.loadAll()).firstWhere(
          (a) => a.id == 'a1',
        );
        expect(a1.balanceCents, 10000 - 1250);
      },
    );

    test('two sends in a row share one balance refresh', () async {
      await (await entries.save(draft())).sending;
      await (await entries.save(draft(cents: 100))).sending;
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(sure.accountsCalls, hasLength(1));
    });

    test('an entry that is already synced is not sent again', () async {
      final saved = await entries.save(draft());
      await saved.sending;
      sure.requests.clear();
      final opening = await connection.openSession();
      final result = await env.newUploader().upload(
        saved.localId,
        opening.session!,
      );
      expect(result.status.name, 'skipped');
      expect(sure.createCalls, isEmpty);
    });
  });

  group('when the server cannot be reached at all', () {
    test(
      'offline from the start: saved on the phone, nothing sent, nothing lost',
      () async {
        sure.upHosts.clear();
        await connection.checkConnection(force: true);
        expect(connection.phase, ConnectionPhase.offline);
        sure.requests.clear();

        final saved = await entries.save(draft());
        final report = await saved.sending;
        expect(report.result, SendResult.offline);
        expect(sure.createCalls, isEmpty);

        final entry = await only();
        expect(entry.syncState, SyncState.pendingCreate);
        expect(entry.attempt, SendAttempt.none);
        expect(entry.lastError, 'offline');
        expect(entry.amountCents, 1250);
        await entries.load();
        expect(entries.notSyncedCount, 1);
      },
    );

    test(
      'the connection drops right after a good check: the request may or may '
      'not have left, so it is "unclear"',
      () async {
        sure.upHosts.clear(); // airplane mode; the last check was seconds ago
        final saved = await entries.save(draft());
        final report = await saved.sending;
        expect(report.result, SendResult.uncertain);
        final entry = await byId(saved.localId);
        expect(entry.syncState, SyncState.pendingCreate);
        expect(entry.attempt, SendAttempt.unknown);
        expect(entry.lastError, 'network');
        expect(entry.amountCents, 1250);
      },
    );

    test(
      'no key stored: saved, and the report says the key is the problem',
      () async {
        await connection.removeKey();
        final report = await (await entries.save(draft())).sending;
        expect(report.result, SendResult.keyProblem);
        expect((await only()).syncState, SyncState.pendingCreate);
      },
    );

    test(
      'an address that answers with another family: nothing is sent',
      () async {
        sure.family = '99999999-2222-3333-4444-555555555555';
        await connection.checkConnection(force: true);
        expect(connection.phase, ConnectionPhase.wrongFamily);
        sure.requests.clear();
        final report = await (await entries.save(draft())).sending;
        expect(report.result, SendResult.wrongFamily);
        expect(sure.createCalls, isEmpty, reason: 'the key is not sent there');
        expect((await only()).lastError, 'wrong_family');
      },
    );
  });

  group('when the send goes wrong (plan 6.3)', () {
    test(
      'request never arrives: pending, attempt unknown, account locked',
      () async {
        sure.failCreateCalls = 1;
        final saved = await entries.save(draft());
        final report = await saved.sending;
        expect(report.result, SendResult.uncertain);
        final entry = await byId(saved.localId);
        expect(entry.syncState, SyncState.pendingCreate);
        expect(entry.attempt, SendAttempt.unknown);
        expect(entry.attemptedAccountId, 'a1');
        expect(entry.lastError, 'network');
        expect(sure.transactions, isEmpty);
      },
    );

    test(
      'answer lost after the server created it: no duplicate on repeat',
      () async {
        sure.loseCreateResponses = 1;
        final saved = await entries.save(draft());
        expect((await saved.sending).result, SendResult.uncertain);
        expect(sure.transactions, hasLength(1), reason: 'it did arrive');
        expect((await byId(saved.localId)).attempt, SendAttempt.unknown);

        // The same entry is sent again (M4 will do this by itself). Sure
        // recognises the external_id: 200, the same transaction, no second one.
        final opening = await connection.openSession();
        final uploader = env.newUploader();
        final result = await uploader.upload(saved.localId, opening.session!);
        expect(result.status.name, 'sent');
        expect(sure.transactions, hasLength(1));
        expect(sure.createCalls, hasLength(2));
        expect(sure.createdBodies[0]['external_id'], saved.localId);
        expect(sure.createdBodies[1]['external_id'], saved.localId);
        final entry = await byId(saved.localId);
        expect(entry.syncState, SyncState.synced);
        expect(entry.serverId, sure.transactions.single['id']);
      },
    );

    test('a retry goes to the account of the unclear attempt (rule 3)', () async {
      sure.failCreateCalls = 1;
      final saved = await entries.save(draft());
      await saved.sending;
      // Pretend the entry's account was changed on the phone meanwhile.
      final db = await env.holder.get();
      await db.customStatement(
        "UPDATE entries SET account_id = 'a2' WHERE local_id = '${saved.localId}'",
      );
      final opening = await connection.openSession();
      await env.newUploader().upload(saved.localId, opening.session!);
      expect(sure.createdBodies.last['account_id'], 'a1');
    });

    test(
      'HTTP 500 (for example the account is not shared with full control)',
      () async {
        sure.unwritableAccounts.add('a1');
        final report = await (await entries.save(draft())).sending;
        expect(report.result, SendResult.serverError);
        final entry = await only();
        expect(entry.syncState, SyncState.pendingCreate);
        expect(entry.attempt, SendAttempt.unknown);
        expect(entry.lastError, 'server_error');
      },
    );

    test('HTTP 401: the key stops working, the entry waits', () async {
      sure.validKeys
        ..clear()
        ..add(otherKey);
      // The connection check at the start of the send already notices.
      now = now.add(const Duration(minutes: 5));
      final report = await (await entries.save(draft())).sending;
      expect(report.result, SendResult.keyProblem);
      expect(connection.phase, ConnectionPhase.keyRejected);
      expect((await only()).syncState, SyncState.pendingCreate);
    });

    test('HTTP 401 on the create itself keeps the entry and shows the key '
        'problem', () async {
      // The check just passed (key valid), then the key is revoked.
      final first = await entries.save(draft(cents: 100));
      await first.sending;
      sure.validKeys.clear();
      final report = await (await entries.save(draft())).sending;
      expect(report.result, SendResult.keyProblem);
      final waiting = await env.entries.loadNotSynced();
      expect(waiting, hasLength(1));
      expect(waiting.single.lastError, 'unauthorized');
      expect(waiting.single.attempt, SendAttempt.none);
      expect(connection.phase, ConnectionPhase.keyRejected);
    });

    test('HTTP 403 insufficient_scope: a read-only key', () async {
      sure.readOnlyKeys.add(testKey);
      final report = await (await entries.save(draft())).sending;
      expect(report.result, SendResult.keyProblem);
      final entry = await only();
      expect(entry.lastError, 'insufficient_scope');
      expect(entry.syncState, SyncState.pendingCreate);
    });

    test(
      'HTTP 422: needs attention with the code, nothing is dropped',
      () async {
        // The category was deleted in the web app, but the phone still has it.
        sure.removeCategory('c-food');
        final saved = await entries.save(draft());
        final report = await saved.sending;
        expect(report.result, SendResult.refused);
        expect(report.code, 'validation_failed');
        final entry = await byId(saved.localId);
        expect(entry.syncState, SyncState.needsAttention);
        expect(entry.lastError, 'validation_failed');
        expect(entry.attempt, SendAttempt.none);
        expect(entry.amountCents, 1250);
        await entries.load();
        expect(entries.notSyncedCount, 1);
      },
    );

    test('HTTP 429: busy, the entry waits', () async {
      sure.createStatus = 429;
      final report = await (await entries.save(draft())).sending;
      expect(report.result, SendResult.serverBusy);
      expect((await only()).syncState, SyncState.pendingCreate);
    });

    test('the server returns it in another form: needs attention, not "sent"', () async {
      // The server already has this external_id with a different amount, as if
      // it had been edited in the web app after an unclear first send.
      final saved = await entries.save(draft());
      await saved.sending;
      sure.transactions.single['amount_cents'] = 9999;
      final db = await env.holder.get();
      await db.customStatement(
        "UPDATE entries SET sync_state = 'pending_create', server_id = NULL, "
        "attempt = 'unknown' WHERE local_id = '${saved.localId}'",
      );
      final opening = await connection.openSession();
      final result = await env.newUploader().upload(
        saved.localId,
        opening.session!,
      );
      expect(result.status.name, 'differs');
      final entry = await byId(saved.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, 'differs_from_server');
      expect(entry.serverId, isNotNull);
      expect(sure.transactions, hasLength(1));
    });
  });

  test('nothing about an entry reaches the log', () async {
    sure.failCreateCalls = 1;
    await (await entries.save(draft(name: 'Secret bakery note'))).sending;
    await (await entries.save(draft(name: 'Other secret'))).sending;
    final text = logTextWithoutTimes(env.log);
    for (final secret in [
      'Secret bakery',
      'Other secret',
      '12.50',
      '1250',
      testKey,
      'a1',
      'c-food',
      'sure.example',
    ]) {
      expect(text, isNot(contains(secret)), reason: secret);
    }
    expect(text, contains('entrySaved'));
    expect(text, contains('POST /transactions'));
  });
}
