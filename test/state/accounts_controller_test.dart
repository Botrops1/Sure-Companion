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
      expect(c.added, isEmpty);
      expect(c.available, isEmpty);
      expect(c.totals, isEmpty);
      expect(c.updatedAt, isNull);
      expect(c.hasDownloadedAccounts, isFalse);
      c.dispose();
    },
  );

  test(
    'available: offered kinds only, not chosen, not gone, by kind then name',
    () async {
      final listed = [
        api('1', 'Test Wallet'),
        api('2', 'Test Depot', type: 'investment'),
        api('3', 'Test Card', type: 'credit_card'),
        api('4', 'Test Loan', type: 'loan'),
        api('5', 'Test Coins', type: 'crypto'),
        api('6', 'Test Debt', type: 'other_liability'),
        api('7', 'Test Cash', type: 'other_asset'),
        api('8', 'Chosen'),
      ];
      await save([...listed, api('9', 'Vanished')]);
      await env.accounts.setSelected('8', true);
      await env.accounts.replaceFromServer(listed, t1); // '9' is now gone

      final c = env.newAccounts();
      await c.load();
      expect(c.available.map((a) => a.name), [
        'Test Wallet',
        'Test Card',
        'Test Cash',
      ]);
      expect(c.added.map((a) => a.name), ['Chosen']);
      expect(c.hasDownloadedAccounts, isTrue);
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
    expect(c.added.map((a) => a.id), [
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

  test('available: ordered by kind, then by name (issue #42)', () async {
    await save([
      api('1', 'Test House', type: 'property'),
      api('2', 'Test Savings'),
      api('3', 'Test Cash', type: 'other_asset'),
      api('4', 'Test Card', type: 'credit_card'),
      api('5', 'Test Wallet'),
      api('6', 'Test Car', type: 'vehicle'),
      api('7', 'Test Zeta', type: 'future_kind'),
      api('8', 'Test Alpha', type: 'another_kind'),
      api('9', 'test bank'),
    ]);
    final c = env.newAccounts();
    await c.load();
    expect(c.available.map((a) => a.name), [
      'test bank',
      'Test Savings',
      'Test Wallet',
      'Test Card',
      'Test Cash',
      'Test House',
      'Test Car',
      'Test Alpha',
      'Test Zeta',
    ]);
    c.dispose();
  });

  test('onHome is the added accounts the eye is open for (issue #42)', () async {
    await save([
      api('1', 'Test Wallet', cents: 100),
      api('2', 'Test Savings', cents: 200),
      api('3', 'Test Cash', cents: 400),
    ]);
    for (final id in ['1', '2', '3']) {
      await env.accounts.setSelected(id, true);
    }
    final c = env.newAccounts();
    await c.load();
    expect(c.onHome.map((a) => a.id), ['1', '2', '3']);

    await c.setOnHome('2', false);
    await pumpEventQueue();
    expect(c.added.map((a) => a.id), ['1', '2', '3'], reason: 'still added');
    expect(c.onHome.map((a) => a.id), ['1', '3']);
    expect(c.available, isEmpty, reason: 'an added account is not offered');
    expect(c.groups.single.accounts.map((a) => a.id), ['1', '3']);
    expect(c.totals, [const Money(500, 'EUR')], reason: 'the home total');

    // The order is shared: dragging among the added accounts also orders home.
    await c.reorder(2, 0);
    expect(c.added.map((a) => a.id), ['3', '1', '2']);
    expect(c.onHome.map((a) => a.id), ['3', '1']);

    await c.setOnHome('2', true);
    await pumpEventQueue();
    expect(c.onHome.map((a) => a.id), ['3', '1', '2']);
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

    await c.add('1');
    await pumpEventQueue();
    expect(c.added.map((a) => a.id), ['1']);
    expect(c.available, isEmpty);

    await c.remove('1');
    await pumpEventQueue();
    expect(c.added, isEmpty);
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
    expect(c.added.map((a) => a.id), ['1', '2', '3']);

    // Drag A to the end (Flutter's onReorderItem gives the final index).
    final pending = c.reorder(0, 2);
    expect(c.added.map((a) => a.id), ['2', '3', '1'], reason: 'no flicker');
    await pending;
    await pumpEventQueue();
    expect(c.added.map((a) => a.id), ['2', '3', '1']);

    // A new controller (restart) sees the saved order.
    final again = env.newAccounts();
    await again.load();
    expect(again.added.map((a) => a.id), ['2', '3', '1']);

    await c.reorder(2, 0);
    await pumpEventQueue();
    expect(c.added.map((a) => a.id), ['1', '2', '3']);

    // Nonsense positions change nothing.
    await c.reorder(5, 0);
    await c.reorder(1, 1);
    await c.reorder(-1, 0);
    expect(c.added.map((a) => a.id), ['1', '2', '3']);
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
