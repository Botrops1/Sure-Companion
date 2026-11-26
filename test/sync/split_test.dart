// Issue #58: one entry split between two accounts is two ordinary entries.
// They are sent on their own (own external_id), and one failing never loses or
// duplicates the other. Fake server, not a real Sure.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/sync_controller.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;
  late ConnectionController connection;
  late SyncController sync;
  late DateTime now;

  setUp(() async {
    now = DateTime.utc(2026, 11, 26, 9, 15);
    env = AppEnv(clock: () => now);
    env.balanceRefreshDelay = const Duration(milliseconds: 30);
    sure = env.sure;
    sure
      ..setAccount('a1', 'Test Wallet', cents: 10000)
      ..setAccount('a2', 'Test Savings', cents: 5000)
      ..setCategory('c-food', 'Food')
      ..setTag('t-old', 'Holiday');
    connection = env.newConnection();
    await connection.load();
    await connection.addAddress('https://sure.example.ts.net');
    expect(await connection.submitKey(testKey), KeySubmitResult.success);
    await env.accounts.setSelected('a1', true);
    await env.accounts.setSelected('a2', true);
    sync = env.newSync(connection);
    sure.requests.clear();
  });
  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await env.dispose();
  });

  EntryDraft part(String accountId, int cents) => EntryDraft(
    type: EntryType.expense,
    accountId: accountId,
    currency: 'EUR',
    amountCents: cents,
    date: '2026-11-26',
    categoryId: 'c-food',
    name: 'Shared dinner',
    tagIds: const ['t-old'],
  );

  Future<Entry> byId(String id) async => (await env.entries.byId(id))!;

  test('both parts arrive once, each in its own account with its own amount '
      'and external_id, and the same everything else', () async {
    final made = await env.entries.createSplitLocal([
      part('a1', 1250),
      part('a2', 350),
    ]);
    await sync.syncNow();

    expect(sure.createdBodies, hasLength(2));
    final byAccount = {for (final b in sure.createdBodies) b['account_id']: b};
    expect(byAccount['a1']!['amount'], '12.50');
    expect(byAccount['a2']!['amount'], '3.50');
    for (final b in sure.createdBodies) {
      expect(b['date'], '2026-11-26');
      expect(b['name'], 'Shared dinner');
      expect(b['category_id'], 'c-food');
      expect(b['tag_ids'], ['t-old']);
      expect(b['nature'], 'expense');
      expect(b['source'], 'sure_companion');
    }
    expect(
      {for (final b in sure.createdBodies) b['external_id']},
      {made[0].localId, made[1].localId},
    );
    for (final e in made) {
      expect((await byId(e.localId)).syncState, SyncState.synced);
    }
    expect(sure.transactions, hasLength(2));
  });

  test(
    'offline: both wait, nothing is lost, and online both arrive once',
    () async {
      sure.upHosts.clear();
      await connection.checkConnection(force: true);
      final made = await env.entries.createSplitLocal([
        part('a1', 1250),
        part('a2', 350),
      ]);
      await sync.syncNow();
      expect(sure.createCalls, isEmpty);
      for (final e in made) {
        expect((await byId(e.localId)).syncState, SyncState.pendingCreate);
      }
      sure.upHosts.add('sure.example.ts.net');
      await sync.syncNow();
      await sync.syncNow();
      expect(sure.transactions, hasLength(2));
    },
  );

  test('one account refusing the create leaves the other sent, and the '
      'refused one waits and arrives once later', () async {
    sure.unwritableAccounts.add('a2');
    final made = await env.entries.createSplitLocal([
      part('a1', 1250),
      part('a2', 350),
    ]);
    await sync.syncNow();

    expect((await byId(made[0].localId)).syncState, SyncState.synced);
    final refused = await byId(made[1].localId);
    expect(refused.syncState, isNot(SyncState.synced));
    expect(refused.accountId, 'a2');
    expect(refused.money.cents, 350);
    expect(sure.transactions, hasLength(1));

    sure.unwritableAccounts.clear();
    // The queue stops an account after errors; "try again" is a manual send.
    await sync.syncNow();
    final later = await byId(made[1].localId);
    if (later.syncState != SyncState.synced) {
      await env.entries.retryProblem(later.localId);
      await sync.syncNow();
    }
    expect((await byId(made[1].localId)).syncState, SyncState.synced);
    expect(sure.transactions, hasLength(2));
    expect({for (final t in sure.transactions) t['external_id']}, hasLength(2));
  });
}
