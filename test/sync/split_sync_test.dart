// Split entries (plan 14, "Split entries"): an entry made on the phone with two
// or more category parts is created like any entry, and the split follows
// (`POST /transactions/:id/split`). Tested with a fake server shaped like Sure
// v0.7.6's `Api::V1::SplitsController` (not a real Sure).
//
// One test for every rule that matters: the parts add up to the parent, income
// is sent with Sure's sign, the tags go with every part, a lost answer never
// splits twice, a split somebody else made is never overwritten, nothing is
// ever dropped, and the parts are not shown next to their entry.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/split_lines.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/sync_controller.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';

const _november = DatePeriod('2026-11-01', '2026-11-30');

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
      ..setCategory('c-gift', 'Gifts')
      ..setCategory('c-home', 'Household')
      ..setCategory('c-food', 'Food')
      ..setTag('t-1', 'Test Tag')
      ..setMerchant('m-1', 'Test Shop');
    connection = env.newConnection();
    await connection.load();
    await connection.addAddress('https://sure.example.ts.net');
    expect(await connection.submitKey(testKey), KeySubmitResult.success);
    await env.accounts.setSelected('a1', true);
    sync = env.newSync(connection);
    sure.requests.clear();
  });
  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await env.dispose();
  });

  const gifts = SplitLine(categoryId: 'c-gift', cents: 3000);
  const home = SplitLine(categoryId: 'c-home', cents: 2050);

  EntryDraft draft({
    EntryType type = EntryType.expense,
    int cents = 5050,
    List<SplitLine>? splits = const [gifts, home],
    String categoryId = 'c-gift',
    List<String> tagIds = const [],
    String? merchantId,
  }) => EntryDraft(
    type: type,
    accountId: 'a1',
    currency: 'EUR',
    amountCents: cents,
    date: '2026-11-13',
    categoryId: categoryId,
    name: 'Online order',
    tagIds: tagIds,
    merchantId: merchantId,
    splits: splits,
  );

  Future<Entry> byId(String id) async => (await env.entries.byId(id))!;

  Future<Entry> saveOnly([EntryDraft? d]) async {
    now = now.add(const Duration(seconds: 1));
    return env.entries.createLocal(d ?? draft());
  }

  Future<List<Entry>> all() => env.entries.loadHistory(_november);

  int splitPosts() => sure.requests
      .where((r) => r.method == 'POST' && r.url.path.endsWith('/split'))
      .length;

  Future<void> goOffline() async {
    sure.upHosts.clear();
    await connection.checkConnection(force: true);
    expect(connection.phase, ConnectionPhase.offline);
  }

  void goOnline() => sure.upHosts.add('sure.example.ts.net');

  group('the happy path', () {
    test('the entry is created whole, then split; the parts are not shown '
        'twice', () async {
      final e = await saveOnly(draft(tagIds: ['t-1'], merchantId: 'm-1'));
      expect((await byId(e.localId)).hasPendingSplit, isTrue);

      // The sync of the app: send what waits, then download the month.
      await sync.syncNow(download: true);

      // One create with the whole amount, and the first part's category on it.
      expect(sure.createdBodies, hasLength(1));
      expect(sure.createdBodies.single['amount'], '50.50');
      expect(sure.createdBodies.single['category_id'], 'c-gift');
      // Then one split with the parts, in Sure's body shape.
      expect(splitPosts(), 1);
      final parts = sure.splitBodies.single['splits'] as List;
      expect(parts, hasLength(2));
      expect(parts[0]['amount'], '30.00');
      expect(parts[0]['category_id'], 'c-gift');
      expect(parts[1]['amount'], '20.50');
      expect(parts[1]['category_id'], 'c-home');
      // Sure does not copy the tags to the parts, so each part carries them.
      expect(parts[0]['tag_ids'], ['t-1']);
      expect(parts[1]['tag_ids'], ['t-1']);

      // The server holds the parent (excluded) and two parts.
      expect(sure.transactions, hasLength(3));
      final parent = sure.transactions.first;
      expect(parent['split_parent'], isTrue);
      expect(sure.splitChildrenOf(parent['id'] as String), hasLength(2));
      // The parts keep the parent's merchant (Sure copies it).
      expect(
        sure.splitChildrenOf(parent['id'] as String).first['merchant'],
        isNotNull,
      );

      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(entry.splitSent, isTrue);
      expect(entry.isReadOnly, isTrue);
      expect(entry.readOnlyReason, EntryReadOnly.split);
      expect(entry.canEdit, isFalse);
      expect(entry.splitLines!.every((l) => l.serverId != null), isTrue);

      // The history has the entry once. The parts, which the download lists as
      // ordinary transactions, are left out.
      final history = await all();
      expect(history, hasLength(1));
      expect(history.single.localId, e.localId);
      expect(history.single.amountCents, 5050);
    });

    test(
      'an income is split with Sure\'s sign: money in is negative',
      () async {
        await saveOnly(draft(type: EntryType.income));
        await sync.syncNow(download: true);
        final parts = sure.splitBodies.single['splits'] as List;
        expect(parts[0]['amount'], '-30.00');
        expect(parts[1]['amount'], '-20.50');
        expect((await all()).single.splitSent, isTrue);
      },
    );

    test('offline: nothing is sent; online it goes up in order', () async {
      await goOffline();
      final e = await saveOnly();
      await sync.syncNow();
      expect(sure.requests.where((r) => r.method != 'GET'), isEmpty);
      final waiting = await byId(e.localId);
      expect(waiting.syncState, SyncState.pendingCreate);
      expect(waiting.splitLines, hasLength(2));

      goOnline();
      await sync.syncNow();
      expect((await byId(e.localId)).splitSent, isTrue);
      expect(sure.createdBodies, hasLength(1));
      expect(splitPosts(), 1);
    });

    test('a second download does not bring the parts back', () async {
      final e = await saveOnly();
      await sync.syncNow(download: true);
      await sync.syncNow(download: true);
      // The download really happened and listed the parent and both parts.
      expect(
        sure.requests.where(
          (r) =>
              r.method == 'GET' && r.url.path.endsWith('/api/v1/transactions'),
        ),
        isNotEmpty,
      );
      expect(sure.transactions, hasLength(3));
      expect(await all(), hasLength(1));
      expect((await byId(e.localId)).splitSent, isTrue);
    });

    test('an entry without a split sends no split request', () async {
      await saveOnly(draft(splits: null));
      await sync.syncNow();
      expect(splitPosts(), 0);
      expect((await all()).single.splitLines, isNull);
    });
  });

  group('the split step can fail without losing anything', () {
    test('no connection for the split: the entry waits and the split goes up '
        'next time, once', () async {
      final e = await saveOnly();
      sure.failSplitCalls = 1; // before it reaches the server
      await sync.syncNow();
      var entry = await byId(e.localId);
      expect(entry.isWaiting, isTrue);
      expect(entry.hasPendingSplit, isTrue);
      expect(sure.transactions, hasLength(1)); // only the parent

      await sync.syncNow();
      entry = await byId(e.localId);
      expect(entry.splitSent, isTrue);
      expect(sure.transactions, hasLength(3));
      // The parent was created once, never again.
      expect(sure.createdBodies, hasLength(1));
    });

    test('the split arrived but the answer was lost: the repeat finds the same '
        'split and never splits twice (plan 6.4)', () async {
      final e = await saveOnly();
      sure.loseSplitResponses = 1;
      await sync.syncNow();
      expect(sure.transactions, hasLength(3)); // the server did split
      expect((await byId(e.localId)).hasPendingSplit, isTrue);

      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.splitSent, isTrue);
      expect(entry.syncState, SyncState.synced);
      expect(entry.lastError, isNull);
      // Still one set of parts on the server, and the second POST was refused.
      expect(sure.transactions, hasLength(3));
      expect(entry.splitLines!.every((l) => l.serverId != null), isTrue);
      expect(await all(), hasLength(1));
    });

    test('somebody split it differently in the web app first: the phone '
        'asks and overwrites nothing', () async {
      final e = await saveOnly();
      // The parent gets onto the server, but the split request is lost.
      sure.failSplitCalls = 1;
      await sync.syncNow();
      final parentId = (await byId(e.localId)).serverId!;
      sure.splitOnWeb(parentId, [('c-food', 2525), ('c-home', 2525)]);

      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.splitDiffers);
      // The web app's split is untouched.
      expect(sure.splitChildrenOf(parentId), hasLength(2));
      expect(sure.splitChildrenOf(parentId).map((c) => c['amount_cents']), [
        2525,
        2525,
      ]);
      // The phone's entry is still there, with its lines.
      expect(entry.splitLines, hasLength(2));
    });

    test('Sure refuses to split (for example it is pending there): the entry '
        'needs attention, and taking the split away fixes it', () async {
      final e = await saveOnly();
      sure.splitStatus = 422;
      await sync.syncNow();
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.splitRefused);
      expect(sure.transactions, hasLength(1));

      // The user opens it and takes the split away.
      now = now.add(const Duration(seconds: 1));
      expect(
        await env.entries.updateLocal(e.localId, draft(splits: null)),
        EditOutcome.saved,
      );
      await sync.syncNow();
      entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(entry.splitLines, isNull);
      expect(entry.isReadOnly, isFalse);
      expect(splitPosts(), 1); // only the refused one
    });

    test('a refused key stops the split without dropping it', () async {
      final e = await saveOnly();
      sure.readOnlyKeys.add(testKey);
      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.hasPendingSplit, isTrue);
      expect(entry.splitLines, hasLength(2));
    });
  });

  group('review fixes', () {
    test(
      'a delete asked while the split request was on its way is not lost',
      () async {
        final e = await saveOnly();
        sure.loseSplitResponses = 1; // the server splits, the answer is lost
        await sync.syncNow();
        expect((await byId(e.localId)).hasPendingSplit, isTrue);
        // The user deletes the entry before the repeat.
        expect(
          await env.entries.requestDelete(e.localId),
          DeleteOutcome.queued,
        );
        await sync.syncNow();
        // The delete went up (it was never dropped).
        expect(await env.entries.byId(e.localId), isNull);
      },
    );

    test('a part whose category is gone stops the entry before anything is '
        'sent', () async {
      final e = await saveOnly();
      sure.removeCategory('c-home');
      await connection.checkConnection(force: true, refreshLookups: true);
      sure.requests.clear();
      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.categoryGone);
      expect(sure.createdBodies, isEmpty);
    });
  });

  group('editing around a split', () {
    test('edited twice while waiting: only the final parts are sent', () async {
      await goOffline();
      final e = await saveOnly();
      now = now.add(const Duration(seconds: 1));
      const food = SplitLine(categoryId: 'c-food', cents: 1000);
      const home2 = SplitLine(categoryId: 'c-home', cents: 4050);
      await env.entries.updateLocal(e.localId, draft(splits: [food, home2]));
      goOnline();
      await sync.syncNow();
      final parts = sure.splitBodies.single['splits'] as List;
      expect(parts[0]['amount'], '10.00');
      expect(parts[0]['category_id'], 'c-food');
      expect(parts[1]['amount'], '40.50');
      expect(sure.createdBodies.single['category_id'], 'c-gift');
    });

    test('an entry that is already on the server can be split afterwards: '
        'it is read first, then split', () async {
      final e = await saveOnly(draft(splits: null));
      await sync.syncNow();
      expect((await byId(e.localId)).syncState, SyncState.synced);
      sure.requests.clear();

      now = now.add(const Duration(seconds: 1));
      await env.entries.updateLocal(e.localId, draft());
      expect((await byId(e.localId)).syncState, SyncState.pendingUpdate);
      await sync.syncNow();

      // The rule for every change of a synced transaction: read it first.
      expect(
        sure.requests.first.method,
        'GET',
        reason: 'GET before anything is changed',
      );
      expect(splitPosts(), 1);
      expect(sure.patchCalls, isEmpty); // nothing else differed
      expect((await byId(e.localId)).splitSent, isTrue);
    });

    test('changed in the web app after the phone saw it: the split waits for '
        'the user and nothing is overwritten (plan 7)', () async {
      final e = await saveOnly(draft(splits: null));
      await sync.syncNow();
      final id = (await byId(e.localId)).serverId!;
      now = now.add(const Duration(seconds: 1));
      await env.entries.updateLocal(e.localId, draft());
      sure.editOnWeb(id, name: 'Renamed in the web app');
      await sync.syncNow();

      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.conflict);
      expect(splitPosts(), 0);
      expect(sure.transactionById(id)!['name'], 'Renamed in the web app');
      expect(entry.splitLines, hasLength(2)); // kept
    });

    test('a split entry cannot be edited or deleted on the phone', () async {
      final e = await saveOnly();
      await sync.syncNow();
      expect(
        await env.entries.updateLocal(
          e.localId,
          draft(cents: 100, splits: null),
        ),
        EditOutcome.notEditable,
      );
      expect(
        await env.entries.requestDelete(e.localId),
        DeleteOutcome.notAllowed,
      );
    });

    test(
      '"keep the server version" gives up a split that was not sent',
      () async {
        final e = await saveOnly(draft(splits: null));
        await sync.syncNow();
        final id = (await byId(e.localId)).serverId!;
        now = now.add(const Duration(seconds: 1));
        await env.entries.updateLocal(e.localId, draft());
        sure.editOnWeb(id, name: 'Renamed in the web app');
        await sync.syncNow();
        expect(await env.entries.keepServerVersion(e.localId), isTrue);
        final entry = await byId(e.localId);
        expect(entry.syncState, SyncState.synced);
        expect(entry.splitLines, isNull);
        expect(entry.name, 'Renamed in the web app');
      },
    );
  });

  group('the local database', () {
    test('the parts and their categories are counted once each in the "most '
        'used" order', () async {
      await saveOnly();
      final usage = await env.lookups.loadCategoryUsage();
      expect(usage['c-gift'], 1);
      expect(usage['c-home'], 1);
    });
  });
}
