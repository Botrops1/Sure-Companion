import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/category.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/sure_date_format.dart';

void main() {
  group('resolveEntryName (plan 5.3: Sure requires a name)', () {
    test('the note wins', () {
      expect(
        resolveEntryName(note: '  Bread  ', categoryName: 'Food'),
        'Bread',
      );
    });

    test('empty note: the merchant, then the category', () {
      expect(
        resolveEntryName(
          note: '',
          merchantName: 'Corner Bakery',
          categoryName: 'Food',
        ),
        'Corner Bakery',
      );
      expect(resolveEntryName(note: ' ', categoryName: 'Food'), 'Food');
    });

    test('nothing to use: null', () {
      expect(resolveEntryName(note: ' '), isNull);
    });
  });

  group('isoDate', () {
    test('ignores the time of day and the time zone', () {
      expect(isoDate(DateTime(2026, 11, 3, 23, 59)), '2026-11-03');
      expect(isoDate(DateTime.utc(2026, 1, 9, 0, 0)), '2026-01-09');
    });
  });

  group('formatSureDate', () {
    final day = DateTime(2026, 11, 3);
    test('every format Sure v0.7.6 offers', () {
      expect(formatSureDate(day, '%m-%d-%Y'), '11-03-2026');
      expect(formatSureDate(day, '%d.%m.%Y'), '03.11.2026');
      expect(formatSureDate(day, '%d-%m-%Y'), '03-11-2026');
      expect(formatSureDate(day, '%Y-%m-%d'), '2026-11-03');
      expect(formatSureDate(day, '%d/%m/%Y'), '03/11/2026');
      expect(formatSureDate(day, '%Y/%m/%d'), '2026/11/03');
      expect(formatSureDate(day, '%m/%d/%Y'), '11/03/2026');
      expect(formatSureDate(day, '%e/%m/%Y'), '3/11/2026');
      expect(formatSureDate(day, '%Y.%m.%d'), '2026.11.03');
      expect(formatSureDate(day, '%Y%m%d'), '20261103');
      expect(formatSureDate(day, '%d %b %Y'), '03 Nov 2026');
    });

    test('an unknown pattern falls back to the ISO date', () {
      expect(formatSureDate(day, '%A %d'), '2026-11-03');
    });
  });

  group('EntryCategory.label', () {
    test('a subcategory shows its parent', () {
      expect(
        const EntryCategory(
          id: 'b',
          name: 'Bread',
          parentId: 'f',
          parentName: 'Food',
        ).label,
        'Food › Bread',
      );
      expect(const EntryCategory(id: 'f', name: 'Food').label, 'Food');
    });
  });

  test('every enum round-trips through its database text', () {
    for (final t in EntryType.values) {
      expect(EntryType.fromDb(t.dbName), t);
    }
    for (final s in SyncState.values) {
      expect(SyncState.fromDb(s.dbName), s);
    }
    for (final a in SendAttempt.values) {
      expect(SendAttempt.fromDb(a.dbName), a);
    }
  });

  test('the direction of money is decided in one place', () {
    expect(EntryType.income.isCredit, isTrue);
    expect(EntryType.transferIn.isCredit, isTrue);
    expect(EntryType.expense.isCredit, isFalse);
    expect(EntryType.transferOut.isCredit, isFalse);
    Entry entry(EntryType type) => Entry(
      localId: 'x',
      type: type,
      accountId: 'a',
      amountCents: 500,
      currency: 'EUR',
      date: '2026-11-13',
      name: 'n',
      syncState: SyncState.pendingCreate,
      attempt: SendAttempt.none,
      createdAt: DateTime.utc(2026),
    );
    expect(entry(EntryType.expense).signedCents, -500);
    expect(entry(EntryType.income).signedCents, 500);
    expect(entry(EntryType.transferIn).signedCents, 500);
    expect(entry(EntryType.transferOut).signedCents, -500);
  });

  test('only the key codes count as a key problem; a code added later never '
      'does by accident', () {
    for (final code in [
      EntryError.unauthorized,
      EntryError.keyProblem,
      EntryError.forbidden,
      EntryError.insufficientScope,
    ]) {
      expect(EntryError.isKeyProblem(code), isTrue, reason: code);
    }
    for (final code in [
      EntryError.offline,
      EntryError.network,
      EntryError.serverError,
      EntryError.rateLimited,
      EntryError.wrongFamily,
      EntryError.accountGone,
      'some_code_added_in_m6',
    ]) {
      expect(EntryError.isKeyProblem(code), isFalse, reason: code);
    }
  });
}
