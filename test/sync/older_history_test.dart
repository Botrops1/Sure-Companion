// Issue #19: "Load older" with a fake server (not a real Sure). Decisions: one
// month per tap, older entries are view-only. Issue #70: the older months stay
// on the phone across sessions and are read again from the server (the first
// download of a session, and every pull down).
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_transaction.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/entries_controller.dart';
import 'package:sure_companion/state/sync_controller.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;
  late ConnectionController connection;
  late EntriesController entries;

  var now = DateTime.utc(2026, 11, 13, 9, 15);

  setUp(() async {
    now = DateTime.utc(2026, 11, 13, 9, 15);
    env = AppEnv(clock: () => now);
    sure = env.sure;
    sure
      ..setAccount('a1', 'Test Wallet', cents: 10000)
      ..setCategory('c-food', 'Food');
    connection = env.newConnection();
    await connection.load();
    await connection.addAddress('https://sure.example.ts.net');
    expect(await connection.submitKey(testKey), KeySubmitResult.success);
    await env.accounts.setSelected('a1', true);
    entries = env.newEntries(connection);
    await entries.load();
  });
  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    entries.dispose();
    await env.dispose();
  });

  String web(String date, {String name = 'Old bread'}) =>
      sure.addWebTransaction(
        accountId: 'a1',
        date: date,
        cents: 500,
        name: name,
        categoryId: 'c-food',
      );

  test('periodBefore: calendar months and a month that starts on the 25th', () {
    expect(
      periodBefore(const DatePeriod('2026-11-01', '2026-11-30')),
      const DatePeriod('2026-10-01', '2026-10-31'),
    );
    expect(
      periodBefore(const DatePeriod('2026-01-01', '2026-01-31')),
      const DatePeriod('2025-12-01', '2025-12-31'),
    );
    expect(
      periodBefore(const DatePeriod('2026-11-25', '2026-12-24')),
      const DatePeriod('2026-10-25', '2026-11-24'),
    );
    expect(
      periodBefore(const DatePeriod('2026-03-01', '2026-03-31')),
      const DatePeriod('2026-02-01', '2026-02-28'),
    );
  });

  test('one tap loads exactly one month, stored view-only', () async {
    web('2026-10-20');
    web('2026-09-10', name: 'Two months ago');
    expect(entries.historyPeriod, const DatePeriod('2026-11-01', '2026-11-30'));

    sure.requests.clear();
    expect(await entries.loadOlder(), OlderResult.loaded);

    expect(entries.historyPeriod, const DatePeriod('2026-10-01', '2026-11-30'));
    expect(entries.history.map((e) => e.name), ['Old bread']);
    final old = entries.history.single;
    expect(old.readOnlyReason, EntryReadOnly.older);
    expect(old.canEdit, isFalse);
    // One request series for that month only: a single page, the right range.
    final lists = sure.requests.where(
      (r) => r.url.path.endsWith('/api/v1/transactions'),
    );
    expect(lists, hasLength(1));
    expect(lists.single.url.queryParameters['start_date'], '2026-10-01');
    expect(lists.single.url.queryParameters['end_date'], '2026-10-31');

    // The next tap goes one month further back.
    expect(await entries.loadOlder(), OlderResult.loaded);
    expect(entries.history.map((e) => e.name), ['Old bread', 'Two months ago']);
  });

  test('an empty month says so, and the range still moves back', () async {
    expect(await entries.loadOlder(), OlderResult.empty);
    expect(entries.olderMonths, 1);
  });

  test('offline: nothing changes', () async {
    sure.upHosts.clear();
    expect(await entries.loadOlder(), OlderResult.offline);
    expect(entries.olderMonths, 0);
    expect(entries.historyPeriod, const DatePeriod('2026-11-01', '2026-11-30'));
  });

  test('a server error changes nothing', () async {
    web('2026-10-20');
    sure.listStatus = 500;
    expect(await entries.loadOlder(), OlderResult.problem);
    expect(entries.olderMonths, 0);
    expect(entries.history, isEmpty);
  });

  test('never goes back further than the safety limit', () async {
    for (var i = 0; i < EntriesController.maxOlderMonths; i++) {
      await entries.loadOlder();
    }
    expect(entries.canLoadOlder, isFalse);
    sure.requests.clear();
    expect(await entries.loadOlder(), OlderResult.problem);
    expect(sure.requests, isEmpty);
  });

  test('an older entry cannot be deleted from the phone', () async {
    web('2026-10-20');
    await entries.loadOlder();
    final old = entries.history.single;
    expect(
      await env.entries.requestDelete(old.localId),
      DeleteOutcome.notAllowed,
    );
    expect((await env.entries.byId(old.localId)), isNotNull);
  });

  List<Uri> listRequests() => [
    for (final r in sure.requests)
      if (r.url.path.endsWith('/api/v1/transactions')) r.url,
  ];

  test('a new session keeps the older months, and keeps what waits', () async {
    web('2026-10-20');
    await entries.loadOlder();
    // An old entry that has not been sent stays whatever its date.
    final unsent = await env.entries.createLocal(
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 100,
        date: '2026-09-02',
        categoryId: 'c-food',
        name: 'Unsent',
      ),
    );
    await env.entries.markNeedsAttention(unsent.localId, 'validation_failed');
    // A new session: new controllers and a new download.
    final entries2 = env.newEntries(connection);
    await env.sync!.syncNow(download: true);
    await entries2.load();
    expect(
      entries2.historyPeriod,
      const DatePeriod('2026-10-01', '2026-11-30'),
    );
    expect(entries2.olderMonths, 1);
    expect(entries2.history.map((e) => e.name), ['Old bread', 'Unsent']);
    expect(entries2.history.first.readOnlyReason, EntryReadOnly.older);
    entries2.dispose();
  });

  test('the first download of a new session reads the older months again: '
      'web changes arrive, deleted ones go, new ones come', () async {
    final changed = web('2026-10-20');
    final deleted = web('2026-10-05', name: 'Deleted on the web');
    await entries.loadOlder();
    expect(entries.history, hasLength(2));

    sure.transactionById(changed)!['name'] = 'Renamed on the web';
    sure.transactions.removeWhere((t) => t['id'] == deleted);
    web('2026-10-12', name: 'Added on the web');

    sure.requests.clear();
    final entries2 = env.newEntries(connection);
    await env.sync!.syncNow(download: true);
    await entries2.load();
    expect(entries2.history.map((e) => e.name), [
      'Renamed on the web',
      'Added on the web',
    ]);
    expect(
      entries2.history.every((e) => e.readOnlyReason == EntryReadOnly.older),
      isTrue,
    );
    // The current month, then one request for all older months together.
    final lists = listRequests();
    expect(lists, hasLength(2));
    expect(lists[1].queryParameters['start_date'], '2026-10-01');
    expect(lists[1].queryParameters['end_date'], '2026-10-31');

    // Later downloads of the same session read only the current month ...
    sure.requests.clear();
    await env.sync!.syncNow(download: true);
    expect(listRequests(), hasLength(1));
    // ... but a pull down reads the older months again.
    sure.requests.clear();
    await env.sync!.refresh();
    expect(listRequests(), hasLength(2));
    entries2.dispose();
  });

  test('no older months kept: no extra request', () async {
    sure.requests.clear();
    final entries2 = env.newEntries(connection);
    await env.sync!.syncNow(download: true);
    expect(listRequests(), hasLength(1));
    expect(listRequests().single.queryParameters['start_date'], '2026-11-01');
    entries2.dispose();
  });

  test('when the month ends, the month that was current stays (view only)', () async {
    web('2026-11-10', name: 'November bread');
    await env.sync!.syncNow(download: true);
    await entries.load();
    expect(entries.history.single.canEdit, isTrue);

    // December: a new session downloads the new month and reads November again.
    now = DateTime.utc(2026, 12, 2, 9, 15);
    sure.requests.clear();
    final entries2 = env.newEntries(connection);
    await env.sync!.syncNow(download: true);
    await entries2.load();
    expect(entries2.period, const DatePeriod('2026-12-01', '2026-12-31'));
    expect(
      entries2.historyPeriod,
      const DatePeriod('2026-11-01', '2026-12-31'),
    );
    final kept = entries2.history.single;
    expect(kept.name, 'November bread');
    expect(kept.readOnlyReason, EntryReadOnly.older);
    final lists = listRequests();
    expect(lists, hasLength(2));
    expect(lists[1].queryParameters['start_date'], '2026-11-01');
    expect(lists[1].queryParameters['end_date'], '2026-11-30');

    // "Load older" goes on from the oldest kept month.
    sure.requests.clear();
    expect(await entries2.loadOlder(), OlderResult.empty);
    expect(listRequests().single.queryParameters['start_date'], '2026-10-01');
    expect(
      entries2.historyPeriod,
      const DatePeriod('2026-10-01', '2026-12-31'),
    );
    entries2.dispose();
  });

  test('a failed refresh of the older months is not repeated on every '
      'download, only by a pull down', () async {
    web('2026-10-20');
    await entries.loadOlder();
    sure.listFailsBefore = '2026-11-01';
    final entries2 = env.newEntries(connection);
    sure.requests.clear();
    await env.sync!.syncNow(download: true);
    expect(listRequests(), hasLength(2)); // month, then the failed refresh
    // Nothing was lost.
    await entries2.load();
    expect(entries2.history.map((e) => e.name), ['Old bread']);
    expect(env.sync!.lastDownloadStop, isNull);

    sure.requests.clear();
    await env.sync!.syncNow(download: true);
    expect(listRequests(), hasLength(1));

    sure.listFailsBefore = null;
    sure.requests.clear();
    await env.sync!.refresh();
    expect(listRequests(), hasLength(2));
    entries2.dispose();
  });

  test('a pull down whose month download fails asks for the older months '
      'again with the next download', () async {
    web('2026-10-20');
    await entries.loadOlder();
    await env.sync!.syncNow(download: true); // the session's refresh is done
    sure.listStatus = 500;
    await env.sync!.refresh();
    sure.listStatus = null;
    sure.requests.clear();
    await env.sync!.syncNow(download: true);
    final lists = listRequests();
    expect(lists, hasLength(2));
    expect(lists[1].queryParameters['start_date'], '2026-10-01');
  });

  test('older months loaded by an earlier version are kept and refreshed '
      'after the update', () async {
    final id = web('2026-09-15', name: 'Loaded before the update');
    // What the earlier version left: a view-only copy, no kept-from date.
    await env.entries.mergeServerTransactions(
      [
        ApiTransaction.fromJson(
          sure.transactionById(id)!,
          alreadyExisted: true,
        )!,
      ],
      accountIds: {'a1'},
      period: const DatePeriod('2026-09-01', '2026-09-30'),
      complete: true,
      viewOnly: true,
    );
    expect(await env.entries.historyKeptFrom(), isNull);
    sure.transactionById(id)!['name'] = 'Renamed on the web';

    final entries2 = env.newEntries(connection);
    sure.requests.clear();
    await env.sync!.syncNow(download: true);
    await entries2.load();
    expect(await env.entries.historyKeptFrom(), '2026-09-01');
    expect(
      entries2.historyPeriod,
      const DatePeriod('2026-09-01', '2026-11-30'),
    );
    expect(entries2.history.map((e) => e.name), ['Renamed on the web']);
    expect(listRequests()[1].queryParameters['start_date'], '2026-09-01');
    entries2.dispose();
  });

  test(
    'within a session, a download keeps the older months already loaded',
    () async {
      web('2026-10-20');
      await entries.loadOlder();
      await env.sync!.syncNow(download: true);
      await entries.load();
      expect(entries.history.map((e) => e.name), ['Old bread']);
    },
  );

  test(
    'an entry that moved into the current month becomes editable again',
    () async {
      final id = web('2026-10-31');
      await entries.loadOlder();
      expect(entries.history.single.canEdit, isFalse);
      sure.transactionById(id)!['date'] = '2026-11-02';
      await env.sync!.syncNow(download: true);
      await entries.load();
      final now = entries.history.single;
      expect(now.date, '2026-11-02');
      expect(now.canEdit, isTrue);
    },
  );
}
