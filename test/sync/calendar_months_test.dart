// Issue #88: the history and its download use calendar months, whatever day
// the family's month starts on; budgets keep the family's month. Fake server.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/date_period.dart';
import 'package:sure_companion/domain/history_filter.dart';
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

  // Before the 15th: the family's month is 15 October to 14 November.
  var now = DateTime.utc(2026, 11, 13, 9, 15);

  setUp(() async {
    now = DateTime.utc(2026, 11, 13, 9, 15);
    env = AppEnv(clock: () => now);
    sure = env.sure
      ..familyMonthStartDay = 15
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

  String web(String date, String name) => sure.addWebTransaction(
    accountId: 'a1',
    date: date,
    cents: 500,
    name: name,
    categoryId: 'c-food',
  );

  List<Uri> listRequests() => [
    for (final r in sure.requests)
      if (r.url.path.endsWith('/api/v1/transactions')) r.url,
  ];

  test('calendarMonthBefore: a whole month, or the days back to the 1st', () {
    expect(
      calendarMonthBefore('2026-11-01'),
      const DatePeriod('2026-10-01', '2026-10-31'),
    );
    expect(
      calendarMonthBefore('2026-10-15'),
      const DatePeriod('2026-10-01', '2026-10-14'),
    );
    expect(
      calendarMonthBefore('2026-03-01'),
      const DatePeriod('2026-02-01', '2026-02-28'),
    );
  });

  test('a family month from the 15th: the history is still November; '
      'budgets keep the family month', () async {
    web('2026-11-02', 'Early November');
    web('2026-10-20', 'Late October');
    sure.requests.clear();
    await env.sync!.syncNow(download: true);
    await entries.load();

    expect(entries.historyMonth, const DatePeriod('2026-11-01', '2026-11-30'));
    expect(entries.period, const DatePeriod('2026-10-15', '2026-11-14'));
    expect(entries.history.map((e) => e.name), ['Early November']);
    final first = listRequests().first;
    expect(first.queryParameters['start_date'], '2026-11-01');
    expect(first.queryParameters['end_date'], '2026-11-30');

    // "Load one older month" adds the whole of October.
    sure.requests.clear();
    expect(await entries.loadOlder(), OlderResult.loaded);
    expect(entries.historyPeriod, const DatePeriod('2026-10-01', '2026-11-30'));
    expect(entries.history.map((e) => e.name), [
      'Early November',
      'Late October',
    ]);
    expect(listRequests().single.queryParameters['start_date'], '2026-10-01');
  });

  test('"This month" and "Last month" are calendar months', () {
    const filter = HistoryFilter(dates: DatePreset.thisPeriod);
    final today = DateTime(2026, 11, 13);
    const november = DatePeriod('2026-11-01', '2026-11-30');
    expect(filter.range(today, november), november);
    expect(
      const HistoryFilter(dates: DatePreset.lastPeriod).range(today, november),
      const DatePeriod('2026-10-01', '2026-10-31'),
    );
  });

  test('budgets keep the family month: the budget from the 15th is found '
      '(review of issue #88)', () async {
    sure.setBudget('b1', '2026-10-15', left: {'c-food': 4500});
    await env.sync!.syncNow(download: true);
    await entries.load();
    final left = entries.budgetLeft('c-food', 'EUR', '2026-11-13');
    expect(left, isNotNull);
  });

  test('recent entries: last month counts on the 1st, a planned entry '
      'later this month does not (review of issue #88)', () async {
    web('2026-11-28', 'Planned rent');
    web('2026-11-12', 'Last week');
    now = DateTime.utc(2026, 11, 13, 9, 15);
    await env.sync!.syncNow(download: true);
    await entries.load();
    final names = [for (final i in entries.recentItems) i.entry!.name];
    expect(names, ['Last week']);

    // A new month: November's entries stay among the recent ones, also
    // without "Load older".
    now = DateTime.utc(2026, 12, 1, 8, 0);
    await entries.load();
    expect(entries.historyMonth, const DatePeriod('2026-12-01', '2026-12-31'));
    expect([
      for (final i in entries.recentItems) i.entry!.name,
    ], containsAll(['Planned rent', 'Last week']));
  });
}
