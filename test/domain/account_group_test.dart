import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/account.dart';
import 'package:sure_companion/domain/money.dart';

Account account(String id, String currency, int cents, {bool gone = false}) =>
    Account(
      id: id,
      name: 'Test $id',
      accountType: 'depository',
      currency: currency,
      balanceCents: cents,
      fetchedAt: DateTime.utc(2026, 11, 13),
      selected: true,
      sortOrder: 0,
      goneOnServerAt: gone ? DateTime.utc(2026, 11, 14) : null,
    );

void main() {
  group('groupAccountsByCurrency (issue #29)', () {
    test('nothing in, nothing out', () {
      expect(groupAccountsByCurrency(const []), isEmpty);
    });

    test('accounts of one currency are joined, even when another currency '
        'sits between them; the user\'s order decides', () {
      final groups = groupAccountsByCurrency([
        account('a1', 'EUR', 1000),
        account('u1', 'USD', 500),
        account('a2', 'EUR', 250),
      ]);
      expect([for (final g in groups) g.currency], ['EUR', 'USD']);
      expect([for (final a in groups[0].accounts) a.id], ['a1', 'a2']);
      expect([for (final a in groups[1].accounts) a.id], ['u1']);
      expect(groups[0].total, const Money(1250, 'EUR'));
      expect(groups[1].total, const Money(500, 'USD'));
    });

    test('a negative balance lowers the total', () {
      final groups = groupAccountsByCurrency([
        account('a1', 'EUR', 1000),
        account('a2', 'EUR', -400),
      ]);
      expect(groups.single.total, const Money(600, 'EUR'));
    });

    test('an account the server no longer lists stays in its card but is '
        'not added up', () {
      final groups = groupAccountsByCurrency([
        account('a1', 'EUR', 1000),
        account('a2', 'EUR', 9999, gone: true),
      ]);
      expect(groups.single.accounts, hasLength(2));
      expect(groups.single.total, const Money(1000, 'EUR'));
    });

    test('a currency with only gone accounts has no total', () {
      final groups = groupAccountsByCurrency([
        account('u1', 'USD', 700, gone: true),
      ]);
      expect(groups.single.accounts, hasLength(1));
      expect(groups.single.total, isNull);
    });
  });
}
