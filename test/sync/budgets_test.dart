// Issue #18: the remaining budget under the category field, with a fake server
// (not a real Sure). The JSON shape is assumed from docs/sure-api-findings.md,
// NOT yet checked against a real Sure v0.7.6.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_budget.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/entries_controller.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;
  late ConnectionController connection;
  late EntriesController entries;
  late DateTime now;

  setUp(() async {
    now = DateTime.utc(2026, 11, 13, 9, 15);
    env = AppEnv(clock: () => now);
    sure = env.sure;
    sure
      ..setAccount('a1', 'Test Wallet', cents: 10000)
      ..setCategory('c-food', 'Groceries')
      ..setCategory(
        'c-snack',
        'Snacks',
        parentId: 'c-food',
        parentName: 'Groceries',
      )
      ..setCategory('c-fun', 'Fun');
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

  Future<void> download() async {
    await env.sync!.syncNow(download: true);
    await entries.load();
  }

  BudgetLeft? left(
    String? category, {
    String date = '2026-11-13',
    String c = 'EUR',
  }) => entries.budgetLeft(category, c, date);

  EntryDraft draft({
    String category = 'c-food',
    int cents = 1000,
    String date = '2026-11-13',
    EntryType type = EntryType.expense,
  }) => EntryDraft(
    type: type,
    accountId: 'a1',
    currency: 'EUR',
    amountCents: cents,
    date: date,
    categoryId: category,
    name: 'Test',
  );

  group('reading the server', () {
    test('one request to find the budget, one to read it; the list is '
        'never the category list', () async {
      sure.setBudget('b1', '2026-11-01', left: {'c-food': 4500});
      sure.requests.clear();
      await download();
      final paths = [
        for (final r in sure.requests)
          if (r.url.path.contains('budget')) r.url.path,
      ];
      expect(paths, ['/api/v1/budgets', '/api/v1/budgets/b1']);
      expect(left('c-food')!.cents, 4500);
      expect(left('c-food')!.categoryName, 'Groceries');
    });

    test('a personal budget is ignored; the household one is used', () async {
      sure
        ..setBudget('mine', '2026-11-01', left: {'c-food': 1}, personal: true)
        ..setBudget('home', '2026-11-01', left: {'c-food': 777});
      await download();
      expect(left('c-food')!.cents, 777);
    });

    test('no budget for the month: nothing is shown', () async {
      sure.setBudget('old', '2026-10-01', left: {'c-food': 4500});
      await download();
      expect(left('c-food'), isNull);
    });

    test('a server problem keeps the last known numbers and does not '
        'break the download', () async {
      sure.setBudget('b1', '2026-11-01', left: {'c-food': 4500});
      await download();
      now = now.add(const Duration(minutes: 10));
      sure.budgetsStatus = 500;
      await download();
      expect(left('c-food')!.cents, 4500);
      expect(env.sync!.lastDownloadStop, isNull);
    });

    test('not asked again within five minutes', () async {
      sure.setBudget('b1', '2026-11-01', left: {'c-food': 4500});
      await download();
      sure.requests.clear();
      await download();
      expect(
        sure.requests.where((r) => r.url.path.contains('budget')),
        isEmpty,
      );
      now = now.add(const Duration(minutes: 6));
      await download();
      expect(
        sure.requests.where((r) => r.url.path.contains('budget')),
        hasLength(2),
      );
    });

    test('an answer that is not understood is ignored', () {
      expect(ApiBudget.fromJson({'id': 'x'}), isNull);
      expect(ApiBudgetListItem.listFromJson({'budgets': 'no'}), isNull);
      final partly = ApiBudget.fromJson({
        'id': 'b',
        'start_date': '2026-11-01',
        'currency': 'EUR',
        'budget_categories': [
          {
            'category': {'id': 'c1'},
            'available_to_spend_cents': 'oops',
          },
          {
            'category': {'id': 'c2'},
            'available_to_spend_cents': 100,
          },
        ],
      })!;
      expect(partly.lines.map((l) => l.categoryId), ['c2']);
    });

    test('the budget endpoints are only ever read (GET)', () async {
      sure.setBudget('b1', '2026-11-01', left: {'c-food': 4500});
      await download();
      expect(
        sure.requests
            .where((r) => r.url.path.contains('budget'))
            .every((r) => r.method == 'GET'),
        isTrue,
      );
    });
  });

  group('what the form shows', () {
    setUp(() async {
      sure.setBudget('b1', '2026-11-01', left: {'c-food': 4500, 'c-fun': 0});
      await download();
    });

    test('over budget is negative', () async {
      sure.setBudget('b1', '2026-11-01', left: {'c-food': -1250});
      now = now.add(const Duration(minutes: 6));
      await download();
      expect(left('c-food')!.cents, -1250);
    });

    test('a category without a line shows nothing', () {
      expect(left('c-nope'), isNull);
      expect(left(null), isNull);
    });

    test('a subcategory without its own line uses its parent\'s', () {
      expect(left('c-snack')!.cents, 4500);
      expect(left('c-snack')!.categoryName, 'Groceries');
    });

    test('another currency or a date outside the month shows nothing', () {
      expect(left('c-food', c: 'USD'), isNull);
      expect(left('c-food', date: '2026-10-31'), isNull);
      expect(left('c-food', date: '2026-12-01'), isNull);
    });

    test('entries that only wait on the phone are taken off', () async {
      sure.upHosts.clear();
      await connection.checkConnection(force: true);
      await env.entries.createLocal(draft(cents: 1000));
      await env.entries.createLocal(draft(category: 'c-snack', cents: 250));
      // Not counted: income, another category, another month.
      await env.entries.createLocal(draft(cents: 9999, type: EntryType.income));
      await env.entries.createLocal(draft(category: 'c-fun', cents: 400));
      await env.entries.createLocal(draft(cents: 700, date: '2026-10-20'));
      await entries.load();
      expect(left('c-food')!.cents, 4500 - 1000 - 250);
      expect(left('c-fun')!.cents, -400);
    });

    test('the entry being edited is not counted twice', () async {
      sure.upHosts.clear();
      await connection.checkConnection(force: true);
      final e = await env.entries.createLocal(draft(cents: 1000));
      await entries.load();
      expect(left('c-food')!.cents, 3500);
      expect(
        entries
            .budgetLeft(
              'c-food',
              'EUR',
              '2026-11-13',
              excludeLocalId: e.localId,
            )!
            .cents,
        4500,
      );
    });

    test('once the server has the entry, it is not taken off twice', () async {
      await env.entries.createLocal(draft(cents: 1000));
      await env.sync!.syncNow();
      sure.setBudget('b1', '2026-11-01', left: {'c-food': 3500});
      now = now.add(const Duration(minutes: 6));
      await download();
      expect(left('c-food')!.cents, 3500);
    });
  });
}
