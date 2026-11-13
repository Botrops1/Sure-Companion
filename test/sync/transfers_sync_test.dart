// M7: transfers, with a fake server (not a real Sure).
// A transfer is two entries (halves) with their own ids. These tests cover the
// last row of the table in plan 6.5, the rules of 6.4 for each half, the order
// and partial failures of 6.2 step 4, and what happens after Sure has matched
// the pair as a transfer.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/transfer.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/sync_controller.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';
import '../support/log_text.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;
  late ConnectionController connection;
  late SyncController sync;
  late DateTime now;

  setUp(() async {
    now = DateTime.utc(2026, 11, 13, 9, 15);
    env = AppEnv(clock: () => now);
    env.balanceRefreshDelay = const Duration(milliseconds: 30);
    sure = env.sure;
    sure
      ..setAccount('a1', 'Test Wallet', cents: 10000)
      ..setAccount('a2', 'Test Savings', cents: 5000)
      ..setAccount('a3', 'Test Cash', cents: 0)
      ..setCategory('c-food', 'Food');
    connection = env.newConnection();
    await connection.load();
    await connection.addAddress('https://sure.example.ts.net');
    expect(await connection.submitKey(testKey), KeySubmitResult.success);
    for (final id in ['a1', 'a2', 'a3']) {
      await env.accounts.setSelected(id, true);
    }
    sync = env.newSync(connection);
    sure.requests.clear();
  });
  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await env.dispose();
  });

  const names = {'a1': 'Test Wallet', 'a2': 'Test Savings', 'a3': 'Test Cash'};

  TransferDraft draft({
    String from = 'a1',
    String to = 'a2',
    int cents = 5000,
    String date = '2026-11-13',
    String note = '',
  }) {
    final n = transferHalfNames(
      note: note,
      fromName: names[from]!,
      toName: names[to]!,
    );
    return TransferDraft(
      fromAccountId: from,
      toAccountId: to,
      currency: 'EUR',
      amountCents: cents,
      date: date,
      outName: n.out,
      inName: n.into,
      typedNote: note.isEmpty ? null : note,
    );
  }

  Future<Transfer> reload(Transfer t) async =>
      (await env.entries.loadTransfer(t.groupId))!;

  /// Saved on the phone only.
  Future<Transfer> saveOnly({TransferDraft? d}) async {
    now = now.add(const Duration(seconds: 1));
    return env.entries.createTransferLocal(d ?? draft());
  }

  /// A transfer that is on the server and `synced` on the phone.
  Future<Transfer> syncedTransfer({TransferDraft? d}) async {
    final t = await saveOnly(d: d);
    await sync.syncNow();
    final done = await reload(t);
    expect(done.out!.syncState, SyncState.synced);
    expect(done.into!.syncState, SyncState.synced);
    sure.requests.clear();
    return done;
  }

  Future<void> goOffline() async {
    sure.upHosts.clear();
    await connection.checkConnection(force: true);
    expect(connection.phase, ConnectionPhase.offline);
  }

  void goOnline() => sure.upHosts.add('sure.example.ts.net');

  Future<void> afterBalanceRefresh() =>
      Future<void>.delayed(const Duration(milliseconds: 100));

  int balance(String id) =>
      sure.accounts.firstWhere((a) => a['id'] == id)['balance_cents'] as int;

  group('creating (plan 6.2 step 4, rules 6.4.1 and 6.4.2)', () {
    test('M7 step 1: both halves are saved, sent out-half first, each with its '
        'own external_id, and both balances change', () async {
      final t = await saveOnly();
      expect(t.out!.type, EntryType.transferOut);
      expect(t.into!.type, EntryType.transferIn);
      expect(t.out!.transferGroupId, t.into!.transferGroupId);
      expect(t.out!.accountId, 'a1');
      expect(t.into!.accountId, 'a2');
      expect(t.out!.syncState, SyncState.pendingCreate);

      await sync.syncNow();
      final bodies = sure.createdBodies;
      expect(bodies, hasLength(2));
      expect(bodies[0]['account_id'], 'a1');
      expect(bodies[0]['nature'], 'expense');
      expect(bodies[1]['account_id'], 'a2');
      expect(bodies[1]['nature'], 'income');
      for (final b in bodies) {
        expect(b['amount'], '50.00');
        expect(b['currency'], 'EUR');
        expect(b['date'], '2026-11-13');
        expect(b['source'], 'sure_companion');
        // A transfer has no category, merchant or tags.
        expect(b.containsKey('category_id'), isFalse);
        expect(b.containsKey('merchant_id'), isFalse);
        expect(b['tag_ids'], isEmpty);
      }
      expect(bodies[0]['external_id'], t.out!.localId);
      expect(bodies[1]['external_id'], t.into!.localId);
      expect(bodies[0]['name'], 'Transfer to Test Savings');
      expect(bodies[1]['name'], 'Transfer from Test Wallet');

      final done = await reload(t);
      expect(done.out!.syncState, SyncState.synced);
      expect(done.into!.syncState, SyncState.synced);
      expect(done.out!.serverId, isNotNull);
      expect(done.into!.serverId, isNot(done.out!.serverId));
      await afterBalanceRefresh();
      expect(balance('a1'), 5000);
      expect(balance('a2'), 10000);
    });

    test('a typed note is the description of both halves', () async {
      await saveOnly(d: draft(note: 'Rent share'));
      await sync.syncNow();
      expect(sure.createdBodies.map((b) => b['name']), [
        'Rent share',
        'Rent share',
      ]);
    });

    test('rule 6.4.1: offline, both halves are in the database and nothing is '
        'sent; online, both arrive exactly once', () async {
      await goOffline();
      final t = await saveOnly();
      await sync.syncNow();
      expect(sure.createCalls, isEmpty);
      final waiting = await reload(t);
      expect(waiting.out!.syncState, SyncState.pendingCreate);
      expect(waiting.into!.syncState, SyncState.pendingCreate);
      // Waiting effect per account (decision Q18): one minus, one plus.
      final cents = await env.entries.waitingCentsByAccount();
      expect(cents['a1'], -5000);
      expect(cents['a2'], 5000);

      goOnline();
      await sync.syncNow();
      await sync.syncNow();
      expect(sure.createCalls, hasLength(2));
      expect(sure.transactions, hasLength(2));
    });

    test('the two halves are one entry in the counts of the waiting screen '
        'logic: one group, two rows', () async {
      await goOffline();
      final t = await saveOnly();
      final items = groupTransfers(await env.entries.loadNotSynced());
      expect(items, hasLength(1));
      expect(items.single.transfer!.groupId, t.groupId);
    });
  });

  group('rule 6.4.3 and 6.2 step 4: problems with one half', () {
    test(
      'the out half cannot be sent (server error): the in half is NOT '
      'sent, so the other account never gets money that did not leave',
      () async {
        sure.unwritableAccounts.add('a1');
        final t = await saveOnly();
        await sync.syncNow();
        expect(sure.createCalls, hasLength(1));
        expect(sure.transactions, isEmpty);
        final after = await reload(t);
        expect(after.out!.attempt, SendAttempt.unknown);
        expect(after.into!.attempt, SendAttempt.none);
        expect(after.into!.syncState, SyncState.pendingCreate);

        // The problem is fixed (the account is shared with full control): both
        // arrive, and the out half is sent with the same id as before.
        sure.unwritableAccounts.clear();
        await sync.syncNow();
        expect(sure.transactions, hasLength(2));
        expect(sure.createdBodies[1]['external_id'], t.out!.localId);
        expect(sure.createdBodies[0]['external_id'], t.out!.localId);
      },
    );

    test('the out half is refused (422): needs attention, the in half waits '
        'and nothing is created or dropped', () async {
      sure.createStatus = 422;
      final t = await saveOnly();
      await sync.syncNow();
      final after = await reload(t);
      expect(after.out!.syncState, SyncState.needsAttention);
      expect(after.into!.syncState, SyncState.pendingCreate);
      expect(sure.createCalls, hasLength(1));

      // The user changes the transfer (rule 6): it goes back to waiting and
      // both halves are sent.
      sure.createStatus = null;
      expect(
        await env.entries.updateTransferLocal(t.groupId, draft(cents: 4000)),
        EditOutcome.saved,
      );
      await sync.syncNow();
      expect(sure.transactions, hasLength(2));
      expect(sure.transactions.every((x) => x['amount_cents'] == 4000), isTrue);
    });

    test('plan 6.2 step 4: the out half arrives, the in half fails: the next '
        'run sends only the missing half', () async {
      sure.unwritableAccounts.add('a2');
      final t = await saveOnly();
      await sync.syncNow();
      expect(sure.transactions, hasLength(1));
      var after = await reload(t);
      expect(after.out!.syncState, SyncState.synced);
      expect(after.into!.syncState, SyncState.pendingCreate);

      sure.unwritableAccounts.clear();
      sure.requests.clear();
      await sync.syncNow();
      expect(sure.createdBodies, hasLength(1));
      expect(sure.createdBodies.single['account_id'], 'a2');
      expect(sure.transactions, hasLength(2));
      after = await reload(t);
      expect(after.into!.syncState, SyncState.synced);
    });

    test('rule 6.4.2: an answer that never arrived for the out half: the next '
        'run repeats it with the same id, nothing is created twice', () async {
      sure.loseCreateResponses = 1;
      final t = await saveOnly();
      await sync.syncNow();
      expect(sure.transactions, hasLength(1)); // the server did create it
      expect((await reload(t)).out!.attempt, SendAttempt.unknown);

      await sync.syncNow();
      expect(sure.transactions, hasLength(2));
      expect(sure.createdBodies.map((b) => b['external_id']).toList(), [
        t.out!.localId,
        t.out!.localId,
        t.into!.localId,
      ]);
      final done = await reload(t);
      expect(done.out!.syncState, SyncState.synced);
      expect(done.into!.syncState, SyncState.synced);
    });

    test('plan 6.2 step 3: the out half\'s account is gone on the server: that '
        'half needs attention and the in half waits; choosing another account '
        'sends both', () async {
      await goOffline();
      final t = await saveOnly();
      sure.removeAccount('a1');
      goOnline();
      await connection.checkConnection(force: true);
      await sync.syncNow();
      var after = await reload(t);
      expect(after.out!.syncState, SyncState.needsAttention);
      expect(after.out!.lastError, EntryError.accountGone);
      expect(after.into!.syncState, SyncState.pendingCreate);
      expect(sure.createCalls, isEmpty);

      expect(
        await env.entries.updateTransferLocal(
          t.groupId,
          draft(from: 'a3', to: 'a2'),
        ),
        EditOutcome.saved,
      );
      await sync.syncNow();
      after = await reload(t);
      expect(after.out!.syncState, SyncState.synced);
      expect(after.out!.accountId, 'a3');
      expect(after.into!.syncState, SyncState.synced);
      expect(sure.transactions, hasLength(2));
    });
  });

  group('plan 6.5, last row: edit', () {
    test('a waiting transfer edited twice offline: still two creates, only the '
        'final version is sent', () async {
      await goOffline();
      final t = await saveOnly();
      await env.entries.updateTransferLocal(t.groupId, draft(cents: 6000));
      await env.entries.updateTransferLocal(
        t.groupId,
        draft(cents: 7000, from: 'a3'),
      );
      final waiting = await reload(t);
      expect(waiting.out!.syncState, SyncState.pendingCreate);
      expect(waiting.into!.syncState, SyncState.pendingCreate);
      goOnline();
      await sync.syncNow();
      expect(sure.createdBodies, hasLength(2));
      expect(sure.createdBodies[0]['account_id'], 'a3');
      expect(sure.createdBodies.every((b) => b['amount'] == '70.00'), isTrue);
      expect(sure.patchCalls, isEmpty);
    });

    test(
      'M7: a synced transfer\'s amount changed: both old halves are deleted '
      'and two new ones created, never a PATCH; the transfer stays one',
      () async {
        final t = await syncedTransfer();
        final oldIds = [t.out!.serverId, t.into!.serverId];
        now = now.add(const Duration(seconds: 1));
        expect(
          await env.entries.updateTransferLocal(t.groupId, draft(cents: 6000)),
          EditOutcome.saved,
        );
        var mid = await reload(t);
        expect(mid.out!.syncState, SyncState.pendingUpdate);
        expect(mid.into!.syncState, SyncState.pendingUpdate);

        await sync.syncNow();
        expect(sure.patchCalls, isEmpty);
        expect(sure.deleteCalls, hasLength(2));
        expect(sure.createdBodies, hasLength(2));
        expect(sure.createdBodies[0]['account_id'], 'a1');
        expect(sure.createdBodies[1]['account_id'], 'a2');
        // Fresh ids: the old transactions are gone, the new ones are new.
        expect(sure.createdBodies[0]['external_id'], isNot(t.out!.localId));
        expect(sure.createdBodies[1]['external_id'], isNot(t.into!.localId));
        expect(sure.transactions, hasLength(2));
        expect(
          sure.transactions.every((x) => x['amount_cents'] == 6000),
          isTrue,
        );
        expect(
          sure.transactions.map((x) => x['id']),
          isNot(contains(oldIds[0])),
        );

        mid = await reload(t);
        expect(mid.out!.localId, t.out!.localId);
        expect(mid.out!.syncState, SyncState.synced);
        expect(mid.into!.syncState, SyncState.synced);
        expect(mid.out!.amountCents, 6000);
        expect(mid.into!.amountCents, 6000);
        expect(mid.out!.serverId, isNot(oldIds[0]));
      },
    );

    test('only the "to" account changed (with a typed note, so the names stay '
        'the same): the out half is left alone, only the in half is '
        'replaced', () async {
      final t = await syncedTransfer(d: draft(note: 'Move'));
      await env.entries.updateTransferLocal(
        t.groupId,
        draft(to: 'a3', note: 'Move'),
      );
      expect((await reload(t)).out!.syncState, SyncState.synced);
      await sync.syncNow();
      expect(sure.deleteCalls, hasLength(1));
      expect(sure.createdBodies, hasLength(1));
      expect(sure.createdBodies.single['account_id'], 'a3');
      expect(sure.createdBodies.single['nature'], 'income');
      expect(sure.transactions, hasLength(2));
    });

    test('without a typed note the default names follow the accounts, so '
        'changing the "to" account changes both halves', () async {
      final t = await syncedTransfer();
      await env.entries.updateTransferLocal(t.groupId, draft(to: 'a3'));
      final mid = await reload(t);
      expect(mid.out!.name, 'Transfer to Test Cash');
      expect(mid.out!.syncState, SyncState.pendingUpdate);
      expect(mid.into!.syncState, SyncState.pendingUpdate);
    });

    test(
      'rule 6.4.3: an unclear out half whose account is changed meanwhile is '
      'still sent to the first account; then the change follows as a '
      'replacement',
      () async {
        sure.loseCreateResponses = 1;
        final t = await saveOnly();
        await sync.syncNow();
        expect(sure.transactions, hasLength(1));
        expect(sure.transactions.single['account']['id'], 'a1');

        await env.entries.updateTransferLocal(t.groupId, draft(from: 'a3'));
        await sync.syncNow();
        // The retry went to a1 (locked), then the move to a3 was made.
        expect(sure.createdBodies[1]['account_id'], 'a1');
        expect(sure.transactions, hasLength(2));
        final accountsOnServer = sure.transactions
            .map((x) => x['account']['id'])
            .toSet();
        expect(accountsOnServer, {'a3', 'a2'});
        final done = await reload(t);
        expect(done.out!.syncState, SyncState.synced);
        expect(done.out!.accountId, 'a3');
      },
    );

    test('plan 7: the out half was edited in the web app: nothing is replaced, '
        'the user decides, and the in half waits', () async {
      final t = await syncedTransfer();
      sure.editOnWeb(t.out!.serverId!, cents: 9999);
      await env.entries.updateTransferLocal(t.groupId, draft(cents: 6000));
      await sync.syncNow();
      final after = await reload(t);
      expect(after.out!.syncState, SyncState.needsAttention);
      expect(after.out!.lastError, EntryError.conflict);
      expect(after.into!.syncState, SyncState.pendingUpdate);
      expect(sure.deleteCalls, isEmpty);
      expect(sure.createCalls, isEmpty);

      // "Keep phone version" on the out half: both are replaced.
      expect(await env.entries.keepPhoneVersion(t.out!.localId), isTrue);
      await sync.syncNow();
      expect(sure.transactions, hasLength(2));
      expect(sure.transactions.every((x) => x['amount_cents'] == 6000), isTrue);
    });

    test('a half that is the only one left cannot be edited', () async {
      final t = await syncedTransfer();
      sure.deleteOnWeb(t.into!.serverId!);
      await sync.syncNow(download: true);
      final after = await reload(t);
      expect(after.out, isNotNull);
      expect(after.into, isNull);
      expect(after.canEdit, isFalse);
      expect(
        await env.entries.updateTransferLocal(t.groupId, draft(cents: 100)),
        EditOutcome.notEditable,
      );
    });
  });

  group('plan 6.5, last row: delete', () {
    test('rule 6.4.5: a transfer that was never sent is removed from the '
        'phone, nothing is sent', () async {
      await goOffline();
      final t = await saveOnly();
      expect(
        await env.entries.requestDeleteTransfer(t.groupId),
        DeleteOutcome.removedLocally,
      );
      expect(await env.entries.loadTransfer(t.groupId), isNull);
      goOnline();
      await sync.syncNow();
      expect(sure.createCalls, isEmpty);
      expect(sure.deleteCalls, isEmpty);
    });

    test('M7 step 3: a synced transfer is deleted on the phone and both '
        'halves are deleted on the server', () async {
      final t = await syncedTransfer();
      expect(
        await env.entries.requestDeleteTransfer(t.groupId),
        DeleteOutcome.queued,
      );
      // Gone for the user at once.
      expect(await env.entries.loadHistory(_november), isEmpty);
      await sync.syncNow();
      expect(sure.transactions, isEmpty);
      expect(sure.deleteCalls, hasLength(2));
      expect(await env.entries.loadTransfer(t.groupId), isNull);
      await afterBalanceRefresh();
      expect(balance('a1'), 10000);
      expect(balance('a2'), 5000);
    });

    test(
      'rule 6.4.4: the out half\'s send was unclear: the create is sent '
      'again, then both are deleted; no ghost is left on the server',
      () async {
        sure.loseCreateResponses = 1;
        final t = await saveOnly();
        await sync.syncNow();
        expect(sure.transactions, hasLength(1));
        expect(
          await env.entries.requestDeleteTransfer(t.groupId),
          DeleteOutcome.queued,
        );
        // The in half was never sent: it is simply gone.
        final mid = await reload(t);
        expect(mid.into, isNull);
        expect(mid.out!.syncState, SyncState.pendingDelete);
        expect(mid.out!.serverId, isNull);

        await sync.syncNow();
        expect(sure.transactions, isEmpty);
        expect(sure.createCalls, hasLength(2)); // the lost one and its repeat
        expect(await env.entries.loadTransfer(t.groupId), isNull);
      },
    );

    test(
      'plan 7: the out half was changed in the web app: the delete asks '
      'first, and the in half is not deleted before the user decides',
      () async {
        final t = await syncedTransfer();
        sure.editOnWeb(t.out!.serverId!, cents: 7777);
        await env.entries.requestDeleteTransfer(t.groupId);
        await sync.syncNow();
        var after = await reload(t);
        expect(after.out!.lastError, EntryError.deleteConflict);
        expect(after.into!.syncState, SyncState.pendingDelete);
        expect(sure.deleteCalls, isEmpty);
        expect(sure.transactions, hasLength(2));

        // "Delete anyway": the whole transfer goes.
        expect(
          await env.entries.requestDeleteTransfer(t.groupId),
          DeleteOutcome.queued,
        );
        await sync.syncNow();
        expect(sure.transactions, isEmpty);
        expect(await env.entries.loadTransfer(t.groupId), isNull);
      },
    );

    test('a half that is already gone on the server (deleted in the web app) '
        'is finished by the 404; the other half is deleted', () async {
      final t = await syncedTransfer();
      sure.deleteOnWeb(t.out!.serverId!);
      await env.entries.requestDeleteTransfer(t.groupId);
      await sync.syncNow();
      expect(sure.transactions, isEmpty);
      expect(await env.entries.loadTransfer(t.groupId), isNull);
    });
  });

  group('after Sure matched the pair as a transfer', () {
    test('the halves keep being a transfer made on the phone: not read-only, '
        'type kept by the download', () async {
      final t = await syncedTransfer();
      sure.matchAsTransfer(t.out!.serverId!, t.into!.serverId!);
      await sync.syncNow(download: true);
      final after = await reload(t);
      expect(after.out!.type, EntryType.transferOut);
      expect(after.into!.type, EntryType.transferIn);
      expect(after.out!.isReadOnly, isFalse);
      expect(after.into!.isReadOnly, isFalse);
      expect(after.canEdit, isTrue);
      expect(after.out!.syncState, SyncState.synced);
    });

    test('M7 step 3: a matched transfer can still be deleted on the phone '
        '(both halves)', () async {
      final t = await syncedTransfer();
      sure.matchAsTransfer(t.out!.serverId!, t.into!.serverId!);
      await sync.syncNow(download: true);
      expect(
        await env.entries.requestDeleteTransfer(t.groupId),
        DeleteOutcome.queued,
      );
      await sync.syncNow();
      expect(sure.transactions, isEmpty);
    });

    test('a matched transfer can still be changed (replaced)', () async {
      final t = await syncedTransfer();
      sure.matchAsTransfer(t.out!.serverId!, t.into!.serverId!);
      await sync.syncNow(download: true);
      expect(
        await env.entries.updateTransferLocal(t.groupId, draft(cents: 2500)),
        EditOutcome.saved,
      );
      await sync.syncNow();
      expect(sure.transactions, hasLength(2));
      expect(sure.transactions.every((x) => x['amount_cents'] == 2500), isTrue);
      expect(sure.patchCalls, isEmpty);
    });

    test(
      'a transfer made in the web app is still only shown (read-only)',
      () async {
        final out = sure.addWebTransaction(
          accountId: 'a1',
          date: '2026-11-13',
          cents: 1000,
          transfer: true,
        );
        sure.addWebTransaction(
          accountId: 'a2',
          date: '2026-11-13',
          cents: 1000,
          income: true,
          transfer: true,
        );
        await sync.syncNow(download: true);
        final rows = await env.entries.loadHistory(_november);
        expect(rows, hasLength(2));
        expect(rows.every((e) => e.isReadOnly), isTrue);
        expect(rows.every((e) => !e.type.isTransfer), isTrue);
        expect(out, isNotNull);
      },
    );
  });

  test(
    'the 90-day read does not learn the names of transfer halves as notes',
    () async {
      await syncedTransfer(); // named "Transfer to Test Savings" etc.
      sure.addWebTransaction(
        accountId: 'a1',
        date: '2026-11-10',
        cents: 300,
        name: 'Bakery run',
      );
      // A note of the user that only starts like a default name is a note.
      sure.addWebTransaction(
        accountId: 'a1',
        date: '2026-11-11',
        cents: 900,
        name: 'Transfer to landlord',
      );
      env.withUsageSeed = true;
      final seeded = env.newConnection();
      await seeded.load();
      await seeded.checkConnection(force: true);
      final notes = await env.lookups.loadNotes();
      expect(notes.map((n) => n.text).toSet(), {
        'Bakery run',
        'Transfer to landlord',
      });
    },
  );

  test(
    'the logs of a whole transfer life hold no names, amounts or ids',
    () async {
      final t = await syncedTransfer(d: draft(note: 'Secret rent'));
      await env.entries.updateTransferLocal(
        t.groupId,
        draft(cents: 6543, note: 'Secret rent'),
      );
      await sync.syncNow();
      await env.entries.requestDeleteTransfer(t.groupId);
      await sync.syncNow();
      final text = logTextWithoutTimes(env.log);
      for (final secret in [
        'Test Wallet',
        'Test Savings',
        'Secret rent',
        '65.43',
        '6543',
        t.out!.localId,
        t.groupId,
      ]) {
        expect(text, isNot(contains(secret)));
      }
    },
  );
}

const _november = DatePeriod('2026-11-01', '2026-11-30');
