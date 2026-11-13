// M6: tags and merchants are downloaded and cached; a merchant the user typed is
// made on the server before the transaction that uses it (decision Q7); tags and
// merchant go up with the entry; the reference check knows tags and merchants;
// the 90-day read fills the "most used" order and the note suggestions.
// All with a fake server (not a real Sure).
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/category_order.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/note_suggestions.dart';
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

  Future<void> startApp({bool seed = false}) async {
    env.withUsageSeed = seed;
    connection = env.newConnection();
    await connection.load();
    await connection.addAddress('https://sure.example.ts.net');
    expect(await connection.submitKey(testKey), KeySubmitResult.success);
    await env.accounts.setSelected('a1', true);
    sync = env.newSync(connection);
    sure.requests.clear();
  }

  setUp(() {
    now = DateTime.utc(2026, 11, 13, 9, 15);
    env = AppEnv(clock: () => now);
    env.balanceRefreshDelay = const Duration(milliseconds: 30);
    sure = env.sure;
    sure
      ..setAccount('a1', 'Test Wallet', cents: 10000)
      ..setCategory('c-food', 'Food')
      ..setCategory('c-pay', 'Salary')
      ..setTag('t-trip', 'Trip', color: '#3b82f6')
      ..setTag('t-gift', 'Gift')
      ..setMerchant('m-shop', 'Test Shop')
      ..setMerchant('m-bakery', 'Bakery');
  });
  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await env.dispose();
  });

  EntryDraft draft({
    String categoryId = 'c-food',
    String name = 'Bread',
    String? merchantId,
    String? newMerchantName,
    List<String> tagIds = const [],
    String? typedNote,
  }) => EntryDraft(
    type: EntryType.expense,
    accountId: 'a1',
    currency: 'EUR',
    amountCents: 1250,
    date: '2026-11-13',
    categoryId: categoryId,
    name: name,
    merchantId: merchantId,
    newMerchantName: newMerchantName,
    tagIds: tagIds,
    typedNote: typedNote,
  );

  Future<Entry> byId(String id) async => (await env.entries.byId(id))!;

  Future<Entry> saveOnly(EntryDraft d) async {
    now = now.add(const Duration(seconds: 1));
    return env.entries.createLocal(d);
  }

  group(
    'tags and merchants are downloaded and cached (plan 6.2 step 2, 8)',
    () {
      test('entering the key downloads both lists, with colours', () async {
        await startApp();
        final tags = await env.lookups.loadTags();
        expect(tags.map((t) => t.name), ['Gift', 'Trip']);
        expect(tags.last.color, '#3b82f6');
        final merchants = await env.lookups.loadMerchants();
        expect(merchants.map((m) => m.name), ['Bakery', 'Test Shop']);
        expect((await env.lookups.tagsFetchedAt())!.toUtc(), now);
      });

      test(
        'a check within 24 hours does not download them again; after 24 hours '
        'and on pull to refresh it does',
        () async {
          await startApp();
          now = now.add(const Duration(hours: 23));
          await connection.checkConnection(force: true);
          expect(sure.tagsCalls, isEmpty);
          expect(sure.merchantListCalls, isEmpty);

          now = now.add(const Duration(hours: 2));
          await connection.checkConnection(force: true);
          expect(sure.tagsCalls, hasLength(1));
          expect(sure.merchantListCalls, hasLength(1));

          now = now.add(const Duration(minutes: 5));
          await connection.checkConnection(force: true, refreshLookups: true);
          expect(sure.tagsCalls, hasLength(2));
        },
      );

      test(
        'a tag or merchant the server stops listing stays, flagged',
        () async {
          await startApp();
          sure
            ..removeTag('t-gift')
            ..removeMerchant('m-bakery');
          await connection.checkConnection(force: true, refreshLookups: true);
          final tags = await env.lookups.loadTags();
          expect(tags.firstWhere((t) => t.id == 't-gift').isGone, isTrue);
          expect(tags.firstWhere((t) => t.id == 't-trip').isGone, isFalse);
          final merchants = await env.lookups.loadMerchants();
          expect(
            merchants.firstWhere((m) => m.id == 'm-bakery').isGone,
            isTrue,
          );
        },
      );

      test(
        'a failing tags answer keeps the old list and stores nothing new',
        () async {
          await startApp();
          sure
            ..setTag('t-new', 'New')
            ..tagsStatus = 500;
          await connection.checkConnection(force: true, refreshLookups: true);
          expect(
            (await env.lookups.loadTags()).map((t) => t.id),
            isNot(contains('t-new')),
          );
        },
      );
    },
  );

  group('plan 6.2 step 4: tags and merchant go up with the entry', () {
    test('a create carries merchant_id and the full tag_ids list', () async {
      await startApp();
      final e = await saveOnly(
        draft(merchantId: 'm-shop', tagIds: ['t-trip', 't-gift']),
      );
      await sync.syncNow();
      final body = sure.createdBodies.single;
      expect(body['merchant_id'], 'm-shop');
      expect(body['tag_ids'], ['t-trip', 't-gift']);
      final tx = sure.transactions.single;
      expect(tx['merchant']['id'], 'm-shop');
      expect((tx['tags'] as List).map((t) => t['id']), ['t-trip', 't-gift']);
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(entry.serverVersion!.merchantId, 'm-shop');
      expect(entry.serverVersion!.tagIds, ['t-trip', 't-gift']);
    });

    test('M6 step 3: editing the tags of a synced entry sends the new list; '
        '[] clears them', () async {
      await startApp();
      final e = await saveOnly(draft(tagIds: ['t-trip']));
      await sync.syncNow();
      await env.entries.updateLocal(
        e.localId,
        draft(tagIds: ['t-trip', 't-gift']),
      );
      await sync.syncNow();
      expect(sure.patchedBodies.last['tag_ids'], ['t-trip', 't-gift']);
      expect((sure.transactions.single['tags'] as List), hasLength(2));

      await env.entries.updateLocal(e.localId, draft());
      await sync.syncNow();
      expect(sure.patchedBodies.last['tag_ids'], isEmpty);
      expect(sure.transactions.single['tags'], isEmpty);
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test('a merchant that the server has cannot be removed: the entry keeps '
        'it (Sure ignores a blank merchant)', () async {
      await startApp();
      final e = await saveOnly(draft(merchantId: 'm-shop'));
      await sync.syncNow();
      // The form hides "No merchant" for this entry; the repository holds the
      // line even if a draft without a merchant arrives.
      await env.entries.updateLocal(
        e.localId,
        draft(merchantId: null, name: 'Other'),
      );
      await sync.syncNow();
      expect((await byId(e.localId)).merchantId, 'm-shop');
      expect(sure.transactions.single['merchant']['id'], 'm-shop');
      expect(sure.transactions.single['name'], 'Other');
    });

    test('another merchant replaces the old one', () async {
      await startApp();
      final e = await saveOnly(draft(merchantId: 'm-shop'));
      await sync.syncNow();
      await env.entries.updateLocal(e.localId, draft(merchantId: 'm-bakery'));
      await sync.syncNow();
      expect(sure.transactions.single['merchant']['id'], 'm-bakery');
      expect((await byId(e.localId)).syncState, SyncState.synced);
    });

    test(
      'a web edit of the tags after the phone looked is a conflict (plan 7)',
      () async {
        await startApp();
        final e = await saveOnly(draft(tagIds: ['t-trip']));
        await sync.syncNow();
        sure.editOnWeb((await byId(e.localId)).serverId!, tagIds: ['t-gift']);
        await env.entries.updateLocal(
          e.localId,
          draft(tagIds: ['t-trip'], name: 'Roll'),
        );
        await sync.syncNow();
        final entry = await byId(e.localId);
        expect(entry.syncState, SyncState.needsAttention);
        expect(entry.lastError, EntryError.conflict);
        expect(sure.patchCalls, isEmpty);
      },
    );
  });

  group('decision Q7: a new merchant is made first, with a one-line CSV', () {
    test(
      'M6 step 5: the merchant is made, then the transaction carries its id',
      () async {
        await startApp();
        final e = await saveOnly(draft(newMerchantName: 'Bäckerei "Zum Eck"'));
        await sync.syncNow();

        expect(sure.merchantCreates, ['Bäckerei "Zum Eck"']);
        final post = sure.requests.firstWhere(
          (r) => r.method == 'POST' && r.url.path.endsWith('/merchants'),
        );
        expect(
          post.headers['Content-Type'],
          startsWith('multipart/form-data; boundary='),
        );
        expect(post.headers['X-Api-Key'], testKey);
        // The order: merchant first, then the transaction.
        final paths = [
          for (final r in sure.requests)
            if (r.method == 'POST') r.url.path.split('/').last,
        ];
        expect(paths, ['merchants', 'transactions']);
        final madeId = sure.merchants.last['id'];
        expect(sure.createdBodies.single['merchant_id'], madeId);

        final entry = await byId(e.localId);
        expect(entry.syncState, SyncState.synced);
        expect(entry.merchantId, madeId);
        expect(entry.newMerchantName, isNull);
        // It can be picked at once, without another download.
        expect(
          (await env.lookups.loadMerchants()).map((m) => m.id),
          contains(madeId),
        );
      },
    );

    test(
      'a name the family already has: Sure skips it, the app finds it in the '
      'list and uses it (never a second merchant)',
      () async {
        await startApp();
        // Made in the web app after the phone's last download.
        sure.setMerchant('m-web', 'Fresh Fish');
        await saveOnly(draft(newMerchantName: 'Fresh Fish'));
        await sync.syncNow();
        expect(sure.createdBodies.single['merchant_id'], 'm-web');
        expect(
          sure.merchants.where((m) => m['name'] == 'Fresh Fish'),
          hasLength(1),
        );
      },
    );

    test(
      'offline while making the merchant: nothing of the transaction was '
      'sent, the entry waits, and the retry makes exactly one merchant',
      () async {
        await startApp();
        final e = await saveOnly(draft(newMerchantName: 'Corner Kiosk'));
        sure.failMerchantCreateCalls = 1;
        await sync.syncNow();
        expect(sure.createCalls, isEmpty);
        var entry = await byId(e.localId);
        expect(entry.syncState, SyncState.pendingCreate);
        expect(entry.attempt, SendAttempt.none, reason: 'nothing unclear');
        expect(entry.newMerchantName, 'Corner Kiosk');
        expect(
          sure.merchants.where((m) => m['name'] == 'Corner Kiosk'),
          isEmpty,
        );

        await sync.syncNow();
        entry = await byId(e.localId);
        expect(entry.syncState, SyncState.synced);
        expect(
          sure.merchants.where((m) => m['name'] == 'Corner Kiosk'),
          hasLength(1),
        );
        expect(sure.transactions, hasLength(1));
      },
    );

    test('a server error while making the merchant is tried again later, '
        'without locking the account or counting', () async {
      await startApp();
      final e = await saveOnly(draft(newMerchantName: 'Corner Kiosk'));
      sure.merchantCreateStatus = 500;
      await sync.syncNow();
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.pendingCreate);
      expect(entry.lastError, EntryError.merchantUnavailable);
      expect(entry.attempt, SendAttempt.none);
      expect(entry.attemptCount, 0);
      expect(sure.createCalls, isEmpty);

      await sync.syncNow();
      entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(entry.lastError, isNull);
    });

    test('Sure refuses the new merchant (422): the entry is kept as needs '
        'attention, then "send without a merchant" sends it', () async {
      await startApp();
      final e = await saveOnly(draft(newMerchantName: 'Corner Kiosk'));
      sure.merchantCreateStatus = 422;
      await sync.syncNow();
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.merchantRejected);
      expect(EntryError.needsResolving(entry.lastError), isTrue);
      expect(sure.createCalls, isEmpty);

      expect(await env.entries.replaceMerchant(e.localId, null), isTrue);
      await sync.syncNow();
      entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(sure.createdBodies.single.containsKey('merchant_id'), isFalse);
    });

    test('a read-only key stops the run like for any other send', () async {
      await startApp();
      final e = await saveOnly(draft(newMerchantName: 'Corner Kiosk'));
      sure.readOnlyKeys.add(testKey);
      await sync.syncNow();
      final entry = await byId(e.localId);
      expect(entry.syncState, SyncState.pendingCreate);
      expect(entry.lastError, EntryError.insufficientScope);
      expect(sure.createCalls, isEmpty);
    });

    test(
      'a new merchant on a synced entry is made before the change goes up',
      () async {
        await startApp();
        final e = await saveOnly(draft());
        await sync.syncNow();
        await env.entries.updateLocal(
          e.localId,
          draft(newMerchantName: 'Corner Kiosk'),
        );
        await sync.syncNow();
        expect(sure.merchantCreates, ['Corner Kiosk']);
        expect(sure.transactions.single['merchant']['name'], 'Corner Kiosk');
        expect((await byId(e.localId)).syncState, SyncState.synced);
      },
    );
  });

  group('plan 6.2 step 3: tags and merchants that are gone', () {
    test('a tag deleted on the server stops the entry, which is kept; '
        '"remove the missing tags" sends it without them', () async {
      await startApp();
      final e = await saveOnly(draft(tagIds: ['t-trip', 't-gift']));
      sure.removeTag('t-gift');
      await connection.checkConnection(force: true, refreshLookups: true);
      await sync.syncNow();
      var entry = await byId(e.localId);
      expect(entry.syncState, SyncState.needsAttention);
      expect(entry.lastError, EntryError.tagGone);
      expect(sure.createCalls, isEmpty);
      expect(EntryError.needsResolving(entry.lastError), isTrue);

      expect(await env.entries.removeTags(e.localId, {'t-gift'}), isTrue);
      await sync.syncNow();
      entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(sure.createdBodies.single['tag_ids'], ['t-trip']);
    });

    test('a merchant deleted on the server stops the entry; another merchant '
        'resolves it', () async {
      await startApp();
      final e = await saveOnly(draft(merchantId: 'm-bakery'));
      sure.removeMerchant('m-bakery');
      await connection.checkConnection(force: true, refreshLookups: true);
      await sync.syncNow();
      var entry = await byId(e.localId);
      expect(entry.lastError, EntryError.merchantGone);
      expect(sure.createCalls, isEmpty);

      expect(await env.entries.replaceMerchant(e.localId, 'm-shop'), isTrue);
      await sync.syncNow();
      entry = await byId(e.localId);
      expect(entry.syncState, SyncState.synced);
      expect(sure.createdBodies.single['merchant_id'], 'm-shop');
    });

    test(
      'a merchant of a synced entry cannot be answered with "none"',
      () async {
        await startApp();
        final e = await saveOnly(draft(merchantId: 'm-bakery'));
        await sync.syncNow();
        await env.entries.updateLocal(
          e.localId,
          draft(merchantId: 'm-bakery', name: 'Roll'),
        );
        sure.removeMerchant('m-bakery');
        await connection.checkConnection(force: true, refreshLookups: true);
        await sync.syncNow();
        expect((await byId(e.localId)).lastError, EntryError.merchantGone);
        expect(await env.entries.replaceMerchant(e.localId, null), isFalse);
        expect(await env.entries.replaceMerchant(e.localId, 'm-shop'), isTrue);
      },
    );

    test(
      'a tag the phone has never heard of is not "gone": it may be newer '
      'than the 24-hour list, and Sure answers if it does not exist',
      () async {
        await startApp();
        sure.setTag('t-web', 'Made today');
        final e = await saveOnly(draft(tagIds: ['t-web']));
        await sync.syncNow();
        expect((await byId(e.localId)).syncState, SyncState.synced);
      },
    );
  });

  group('plan 8: the 90-day read (most used order and note suggestions)', () {
    void web(String date, String name, String category, {int n = 1}) {
      for (var i = 0; i < n; i++) {
        sure.addWebTransaction(
          accountId: 'a1',
          date: date,
          cents: 500,
          name: name,
          categoryId: category,
        );
      }
    }

    test('the first check reads the last 90 days of the chosen accounts and '
        'counts categories and notes', () async {
      web('2026-11-10', 'Bäckerei Müller', 'c-food', n: 3);
      web('2026-10-20', 'Salary', 'c-pay'); // named like its category
      web('2026-10-21', 'Fuel', 'c-pay', n: 2);
      web('2026-07-01', 'Too old', 'c-pay'); // before the 90 days
      await startApp(seed: true);
      // The key was entered before an account was chosen; the next check does it.
      await connection.checkConnection(force: true);

      final window = sure.listCalls.firstWhere(
        (r) => r.url.queryParameters['start_date'] == '2026-08-15',
      );
      expect(window.url.queryParameters['end_date'], '2026-11-13');
      expect(window.url.queryParametersAll['account_ids[]'], ['a1']);

      expect(await env.lookups.loadCategoryUsage(), {'c-food': 3, 'c-pay': 3});
      final notes = {
        for (final n in await env.lookups.loadNotes()) n.text: n.useCount,
      };
      expect(notes, {'Bäckerei Müller': 3, 'Fuel': 2});
      expect(suggestNotes(await env.lookups.loadNotes(), 'Bäc'), [
        'Bäckerei Müller',
      ]);
    });

    test(
      'it is not repeated within a week, and then it is: old uses drop out',
      () async {
        web('2026-11-10', 'Bread', 'c-food', n: 2);
        await startApp(seed: true);
        await connection.checkConnection(force: true);
        final calls = sure.listCalls.length;
        await connection.checkConnection(force: true);
        expect(sure.listCalls.length, calls);

        now = now.add(const Duration(days: 8));
        sure.transactions.clear();
        web('2026-11-20', 'Roll', 'c-pay');
        await connection.checkConnection(force: true);
        expect(sure.listCalls.length, calls + 1);
        expect(await env.lookups.loadCategoryUsage(), {'c-pay': 1});
      },
    );

    test(
      'nothing chosen yet: nothing is read (an empty list would mean "all")',
      () async {
        web('2026-11-10', 'Bread', 'c-food');
        env.withUsageSeed = true;
        connection = env.newConnection();
        await connection.load();
        await connection.addAddress('https://sure.example.ts.net');
        expect(await connection.submitKey(testKey), KeySubmitResult.success);
        expect(sure.listCalls, isEmpty);
        expect(await env.lookups.usageSeededAt(), isNull);
      },
    );

    test('it reads at most five pages, and a failure is not shown and is '
        'tried again at the next check', () async {
      web('2026-11-10', 'Bread', 'c-food');
      await startApp(seed: true);
      sure.listStatus = 500;
      await connection.checkConnection(force: true);
      expect(
        connection.phase,
        ConnectionPhase.connected,
        reason: 'a convenience, never an error on the home screen',
      );
      expect(await env.lookups.usageSeededAt(), isNull);
      sure.listStatus = null;
      await connection.checkConnection(force: true);
      expect(await env.lookups.usageSeededAt(), isNotNull);
    });

    test(
      'entries waiting on the phone are counted on top of the answer',
      () async {
        web('2026-11-10', 'Bread', 'c-food');
        await startApp(seed: true);
        await saveOnly(draft(categoryId: 'c-pay', name: 'Pay'));
        sure.requests.clear();
        await connection.checkConnection(force: true);
        final usage = await env.lookups.loadCategoryUsage();
        expect(usage['c-food'], 1);
        expect(usage['c-pay'], 1);
      },
    );
  });

  group('plan 5.4: saving an entry counts it, in the same database write', () {
    test('the category is counted, and a typed note is remembered', () async {
      await startApp();
      await saveOnly(draft(typedNote: 'Bread'));
      await saveOnly(draft(typedNote: 'Bread'));
      await saveOnly(draft(categoryId: 'c-pay', name: 'Salary'));
      expect(await env.lookups.loadCategoryUsage(), {'c-food': 2, 'c-pay': 1});
      final notes = await env.lookups.loadNotes();
      expect(notes.single.text, 'Bread');
      expect(notes.single.useCount, 2);
    });

    test('changing the category of an entry counts the new one; changing the '
        'note remembers it', () async {
      await startApp();
      final e = await saveOnly(draft(typedNote: 'Bread'));
      await env.entries.updateLocal(
        e.localId,
        draft(categoryId: 'c-pay', name: 'Roll', typedNote: 'Roll'),
      );
      expect(await env.lookups.loadCategoryUsage(), {'c-food': 1, 'c-pay': 1});
      expect(
        (await env.lookups.loadNotes()).map((n) => n.text),
        unorderedEquals(['Bread', 'Roll']),
      );
    });

    test('the order setting is kept, and forgetting the old family clears the '
        'lists but not the setting', () async {
      await startApp();
      await saveOnly(draft(typedNote: 'Bread'));
      await env.lookups.setCategorySort(CategorySort.name);
      await env.lookups.deleteAll();
      expect(await env.lookups.loadTags(), isEmpty);
      expect(await env.lookups.loadMerchants(), isEmpty);
      expect(await env.lookups.loadCategoryUsage(), isEmpty);
      expect(await env.lookups.loadNotes(), isEmpty);
      expect(await env.lookups.tagsFetchedAt(), isNull);
      expect((await env.lookups.categorySort()).dbName, 'name');
    });
  });
}
