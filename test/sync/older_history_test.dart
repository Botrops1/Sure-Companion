// Issue #19: "Load older" with a fake server (not a real Sure). Decisions: one
// month per tap, older entries are view-only, and they are dropped again by the
// first download of a new session.
import 'package:flutter_test/flutter_test.dart';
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

  setUp(() async {
    env = AppEnv(clock: () => DateTime.utc(2026, 11, 13, 9, 15));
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

  test('the first download of a new session drops the older copies, but '
      'keeps what waits', () async {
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
    // A new session: a new controller and a new download.
    final sync2 = env.newSync(connection);
    await sync2.syncNow(download: true);
    final rows = await env.entries.loadHistory(
      const DatePeriod('2026-01-01', '2026-12-31'),
    );
    expect(rows.map((e) => e.name), ['Unsent']);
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
