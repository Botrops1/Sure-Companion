import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_account.dart';
import 'package:sure_companion/api/family_settings.dart';
import 'package:sure_companion/domain/money.dart';

import '../support/app_env.dart';

ApiAccount api(
  String id,
  String name, {
  String type = 'depository',
  int cents = 0,
  String currency = 'EUR',
}) => ApiAccount(
  id: id,
  name: name,
  accountType: type,
  currency: currency,
  status: 'active',
  balanceCents: cents,
);

final t1 = DateTime.utc(2026, 11, 13, 10);
const nbsp = ' ';

void main() {
  late AppEnv env;
  setUp(() => env = AppEnv());
  tearDown(() => env.dispose());

  Future<void> save(List<ApiAccount> accounts, {String locale = 'de'}) async {
    await env.family.save(
      FamilySettings(
        id: 'f1',
        name: 'Test Family',
        currency: 'EUR',
        locale: locale,
      ),
      t1,
    );
    await env.accounts.replaceFromServer(accounts, t1);
  }

  test(
    'is not loaded, then loaded and empty, before the first download',
    () async {
      final c = env.newAccounts();
      expect(c.loaded, isFalse);
      await c.load();
      expect(c.loaded, isTrue);
      expect(c.shown, isEmpty);
      expect(c.available, isEmpty);
      expect(c.totals, isEmpty);
      expect(c.updatedAt, isNull);
      expect(c.hasAnyAccounts, isFalse);
      c.dispose();
    },
  );

  test(
    'available: offered kinds only, not chosen, not gone, by name',
    () async {
      await save([
        api('1', 'Test Wallet'),
        api('2', 'Test Depot', type: 'investment'),
        api('3', 'Test Card', type: 'credit_card'),
        api('4', 'Test Loan', type: 'loan'),
        api('5', 'Test Coins', type: 'crypto'),
        api('6', 'Test Debt', type: 'other_liability'),
        api('7', 'Test Cash', type: 'other_asset'),
        api('8', 'Chosen'),
        api('9', 'Vanished'),
      ]);
      await env.accounts.setSelected('8', true);
      await env.accounts.replaceFromServer([
        for (final id in ['1', '2', '3', '4', '5', '6', '7', '8'])
          api(
            id,
            switch (id) {
              '1' => 'Test Wallet',
              '2' => 'Test Depot',
              '3' => 'Test Card',
              '4' => 'Test Loan',
              '5' => 'Test Coins',
              '6' => 'Test Debt',
              '7' => 'Test Cash',
              _ => 'Chosen',
            },
            type: switch (id) {
              '2' => 'investment',
              '3' => 'credit_card',
              '4' => 'loan',
              '5' => 'crypto',
              '6' => 'other_liability',
              '7' => 'other_asset',
              _ => 'depository',
            },
          ),
      ], t1);

      final c = env.newAccounts();
      await c.load();
      expect(c.available.map((a) => a.name), ['Test Cash', 'Test Wallet']);
      expect(c.shown.map((a) => a.name), ['Chosen']);
      expect(c.hasAnyAccounts, isTrue);
      c.dispose();
    },
  );

  test('totals add up per currency, in the order of the list; gone accounts are left out', () async {
    await save([
      api('1', 'A', cents: 1000),
      api('2', 'B', cents: 2550, currency: 'USD'),
      api('3', 'C', cents: -300),
      api('4', 'D', cents: 70000),
    ]);
    for (final id in ['1', '2', '3', '4']) {
      await env.accounts.setSelected(id, true);
    }
    await env.accounts.replaceFromServer([
      api('1', 'A', cents: 1000),
      api('2', 'B', cents: 2550, currency: 'USD'),
      api('3', 'C', cents: -300),
    ], t1);

    final c = env.newAccounts();
    await c.load();
    expect(c.totals, [const Money(700, 'EUR'), const Money(2550, 'USD')]);
    expect(c.shown.map((a) => a.id), [
      '1',
      '2',
      '3',
      '4',
    ], reason: 'gone one stays');
    c.dispose();
  });

  test('money is written the way the family locale says', () async {
    await save([api('1', 'A', cents: 123456)], locale: 'de');
    var c = env.newAccounts();
    await c.load();
    expect(c.money.format(const Money(123456, 'EUR')), '1.234,56$nbsp€');
    c.dispose();

    await save([api('1', 'A', cents: 123456)], locale: 'en');
    c = env.newAccounts();
    await c.load();
    expect(c.money.format(const Money(123456, 'EUR')), '€1,234.56');
    c.dispose();
  });

  test('reloads by itself when the database changes', () async {
    final c = env.newAccounts();
    await c.load();
    var notified = 0;
    c.addListener(() => notified++);

    await save([api('1', 'A', cents: 100)]);
    await pumpEventQueue();
    expect(c.available.map((a) => a.id), ['1']);
    expect(c.updatedAt!.toUtc(), t1);

    await c.show('1');
    await pumpEventQueue();
    expect(c.shown.map((a) => a.id), ['1']);
    expect(c.available, isEmpty);

    await c.hide('1');
    await pumpEventQueue();
    expect(c.shown, isEmpty);
    expect(notified, greaterThan(2));
    c.dispose();
  });

  test('reloads when the database opens after a failed start', () async {
    // The holder tells its listeners when it has opened. A controller created
    // before that (screen shown while the database was not ready) fills itself.
    await save([api('1', 'A')]);
    final c = env.newAccounts();
    env.holder.notifyListeners();
    await pumpEventQueue();
    expect(c.available, hasLength(1));
    c.dispose();
  });

  test('reorder moves the account, shows it at once, and saves it', () async {
    await save([api('1', 'A'), api('2', 'B'), api('3', 'C')]);
    for (final id in ['1', '2', '3']) {
      await env.accounts.setSelected(id, true);
    }
    final c = env.newAccounts();
    await c.load();
    expect(c.shown.map((a) => a.id), ['1', '2', '3']);

    // Drag A to the end (Flutter's onReorderItem gives the final index).
    final pending = c.reorder(0, 2);
    expect(c.shown.map((a) => a.id), ['2', '3', '1'], reason: 'no flicker');
    await pending;
    await pumpEventQueue();
    expect(c.shown.map((a) => a.id), ['2', '3', '1']);

    // A new controller (restart) sees the saved order.
    final again = env.newAccounts();
    await again.load();
    expect(again.shown.map((a) => a.id), ['2', '3', '1']);

    await c.reorder(2, 0);
    await pumpEventQueue();
    expect(c.shown.map((a) => a.id), ['1', '2', '3']);

    // Nonsense positions change nothing.
    await c.reorder(5, 0);
    await c.reorder(1, 1);
    await c.reorder(-1, 0);
    expect(c.shown.map((a) => a.id), ['1', '2', '3']);
    c.dispose();
    again.dispose();
  });

  test('a controller that was disposed ignores late changes', () async {
    final c = env.newAccounts();
    await c.load();
    c.dispose();
    await save([api('1', 'A')]); // must not throw
    await pumpEventQueue();
  });
}
