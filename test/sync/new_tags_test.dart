// Issue #61: tags made on the phone (offline) reach the server before the entry
// that uses them, with a fake server (not a real Sure).
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_lookups.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/shortcut.dart';
import 'package:sure_companion/domain/draft.dart';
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
    now = DateTime.utc(2026, 11, 26, 9, 15);
    env = AppEnv(clock: () => now);
    env.balanceRefreshDelay = const Duration(milliseconds: 30);
    sure = env.sure;
    sure
      ..setAccount('a1', 'Test Wallet', cents: 10000)
      ..setCategory('c-food', 'Food')
      ..setTag('t-old', 'Holiday');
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

  EntryDraft draft({List<String> tagIds = const [], String name = 'Bread'}) =>
      EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 1250,
        date: '2026-11-26',
        categoryId: 'c-food',
        name: name,
        tagIds: tagIds,
      );

  Future<Entry> byId(String id) async => (await env.entries.byId(id))!;

  Future<String> newTag(String name) async {
    final tag = await env.lookups.addPendingTag(name, now);
    expect(tag, isNotNull);
    expect(tag!.isPending, isTrue);
    return tag.id;
  }

  test('a new tag is made before the entry, which is then sent with the '
      "server's id and the local id is gone everywhere", () async {
    final local = await newTag('Gift');
    final entry = await env.entries.createLocal(
      draft(tagIds: [local, 't-old']),
    );
    await env.shortcuts.create(
      ShortcutDraft(
        label: 'Gift',
        type: EntryType.expense,
        accountId: 'a1',
        tagIds: [local],
      ),
    );
    final draftId = await env.drafts.create(
      DraftContent(
        type: EntryType.expense,
        date: '2026-11-26',
        tagIds: [local],
      ),
    );

    await sync.syncNow();

    expect(sure.tagCreates, ['Gift']);
    final serverTag = sure.tags.firstWhere((t) => t['name'] == 'Gift');
    final sent = sure.createdBodies.single;
    expect(sent['tag_ids'], [serverTag['id'], 't-old']);
    final done = await byId(entry.localId);
    expect(done.syncState, SyncState.synced);
    expect(done.tagIds, [serverTag['id'], 't-old']);
    expect((await env.shortcuts.loadAll()).single.tagIds, [serverTag['id']]);
    expect((await env.drafts.byId(draftId))!.content.tagIds, [serverTag['id']]);
    // The local tag is gone, the server's one is in the list.
    expect(await env.lookups.pendingTagsAmong([local]), isEmpty);
    final tags = await env.lookups.loadTags();
    expect(tags.where((t) => t.id == serverTag['id']), hasLength(1));
    expect(tags.any((t) => t.isPending), isFalse);
  });

  test('two entries with the same new tag make it once', () async {
    final local = await newTag('Gift');
    await env.entries.createLocal(draft(tagIds: [local]));
    await env.entries.createLocal(draft(tagIds: [local], name: 'Cake'));
    await sync.syncNow();
    expect(sure.tagCreates, ['Gift']);
    expect(sure.createdBodies, hasLength(2));
    final id = sure.tags.firstWhere((t) => t['name'] == 'Gift')['id'];
    expect(sure.createdBodies.map((b) => b['tag_ids']), [
      [id],
      [id],
    ]);
  });

  test(
    'offline: nothing is sent, nothing is lost; online it arrives',
    () async {
      final local = await newTag('Gift');
      final entry = await env.entries.createLocal(draft(tagIds: [local]));
      sure.failTagCreateCalls = 1;
      await sync.syncNow();
      expect(sure.createCalls, isEmpty);
      var e = await byId(entry.localId);
      expect(e.syncState, SyncState.pendingCreate);
      expect(e.attempt, SendAttempt.none);
      expect(e.tagIds, [local]);
      expect(await env.lookups.pendingTagsAmong([local]), hasLength(1));

      await sync.syncNow();
      e = await byId(entry.localId);
      expect(e.syncState, SyncState.synced);
      expect(sure.tags.where((t) => t['name'] == 'Gift'), hasLength(1));
    },
  );

  test(
    'a server error waits and is tried again, without any transaction',
    () async {
      final local = await newTag('Gift');
      final entry = await env.entries.createLocal(draft(tagIds: [local]));
      sure.tagCreateStatus = 500;
      await sync.syncNow();
      expect(sure.createCalls, isEmpty);
      final e = await byId(entry.localId);
      expect(e.syncState, SyncState.pendingCreate);
      expect(e.lastError, EntryError.tagUnavailable);

      await sync.syncNow();
      expect((await byId(entry.localId)).syncState, SyncState.synced);
    },
  );

  test('the family already has a tag of that name (made in the web app '
      'meanwhile): that tag is used, no second one', () async {
    final local = await newTag('Holiday trip');
    final entry = await env.entries.createLocal(draft(tagIds: [local]));
    sure.setTag('t-web', 'Holiday trip');
    await sync.syncNow();
    final e = await byId(entry.localId);
    expect(e.syncState, SyncState.synced);
    expect(e.tagIds, ['t-web']);
    expect(
      sure.tags.where((t) => t['id'] != 't-old' && t['id'] != 't-web'),
      isEmpty,
    );
    expect(await env.lookups.pendingTagsAmong([local]), isEmpty);
  });

  test('Sure refuses and has no such tag: the entry needs attention, nothing '
      'is sent, and removing the new tags lets it go', () async {
    final local = await newTag('Gift');
    final entry = await env.entries.createLocal(
      draft(tagIds: [local, 't-old']),
    );
    sure.tagCreateStatus = 422;
    await sync.syncNow();
    expect(sure.createCalls, isEmpty);
    var e = await byId(entry.localId);
    expect(e.syncState, SyncState.needsAttention);
    expect(e.lastError, EntryError.tagRejected);
    expect(EntryError.needsResolving(e.lastError), isTrue);
    expect(e.tagIds, [local, 't-old']);

    expect(await env.entries.removeTags(entry.localId, {local}), isTrue);
    await sync.syncNow();
    e = await byId(entry.localId);
    expect(e.syncState, SyncState.synced);
    expect(e.tagIds, ['t-old']);
  });

  test(
    'a changed entry of the server gets its new tag before the PATCH',
    () async {
      final entry = await env.entries.createLocal(draft(tagIds: ['t-old']));
      await sync.syncNow();
      expect((await byId(entry.localId)).syncState, SyncState.synced);
      sure.requests.clear();

      final local = await newTag('Gift');
      await env.entries.updateLocal(
        entry.localId,
        draft(tagIds: ['t-old', local]),
      );
      await sync.syncNow();
      final id = sure.tags.firstWhere((t) => t['name'] == 'Gift')['id'];
      final e = await byId(entry.localId);
      expect(e.syncState, SyncState.synced);
      expect(e.tagIds, ['t-old', id]);
    },
  );

  test('the same name twice, in any case, is one tag; a tag the server has is '
      'returned instead of a copy', () async {
    await env.lookups.replaceTagsFromServer([
      ApiTag(id: 't-old', name: 'Holiday'),
    ], now);
    final a = await env.lookups.addPendingTag('  Gift  ', now);
    final b = await env.lookups.addPendingTag('gift', now);
    expect(b!.id, a!.id);
    final old = await env.lookups.addPendingTag('HOLIDAY', now);
    expect(old!.id, 't-old');
    expect(old.isPending, isFalse);
    expect(await env.lookups.pendingTagsAmong([a.id, b.id]), hasLength(1));
  });

  test('nothing about a tag is logged (names stay on the phone)', () async {
    final local = await newTag('Secret Gift');
    await env.entries.createLocal(draft(tagIds: [local]));
    await sync.syncNow();
    expect(logTextWithoutTimes(env.log), isNot(contains('Secret')));
  });
}
