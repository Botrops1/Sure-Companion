import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/db/app_database.dart';

import '../generated_migrations/schema.dart';

/// Proves that a phone that has the M2 database (version 1) gets the M3 tables
/// without losing anything, and that the result is exactly the schema in
/// `drift_schemas/` (CLAUDE.md: every schema change has a migration test).
void main() {
  late SchemaVerifier verifier;
  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('v1 to v2 keeps the M2 data and adds categories and entries', () async {
    final schema = await verifier.schemaAt(1);

    // What an M2 phone holds: settings, the family and accounts.
    schema.rawDatabase.execute(
      "INSERT INTO settings (key, value) VALUES ('last_used', 'x')",
    );
    schema.rawDatabase.execute(
      'INSERT INTO accounts (id, name, account_type, currency, status, '
      'balance_cents, fetched_at, selected, sort_order) VALUES '
      "('acc-1', 'Test Wallet', 'depository', 'EUR', 'active', 1250, "
      '1700000000, 1, 0)',
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);

    // Old data is still there.
    expect((await db.select(db.settingsTable).get()).single.value, 'x');
    final account = (await db.select(db.accountsTable).get()).single;
    expect(account.name, 'Test Wallet');
    expect(account.balanceCents, 1250);
    expect(account.selected, isTrue);

    // The new tables work, with their defaults.
    await db
        .into(db.categoriesTable)
        .insert(
          CategoriesTableCompanion.insert(
            id: 'cat-1',
            name: 'Food',
            fetchedAt: DateTime.utc(2026, 11, 13),
          ),
        );
    await db
        .into(db.entriesTable)
        .insert(
          EntriesTableCompanion.insert(
            localId: 'e-1',
            type: 'expense',
            accountId: 'acc-1',
            amountCents: 1250,
            currency: 'EUR',
            date: '2026-11-13',
            name: 'Bread',
            origin: 'phone',
            syncState: 'pending_create',
            createdAt: DateTime.utc(2026, 11, 13),
            updatedAt: DateTime.utc(2026, 11, 13),
          ),
        );
    final entry = (await db.select(db.entriesTable).get()).single;
    expect(entry.attempt, 'none');
    expect(entry.attemptCount, 0);
    expect(entry.tagIds, '[]');
    expect(entry.serverId, isNull);
    expect((await db.select(db.categoriesTable).get()).single.name, 'Food');
    await db.close();
  });

  test('a fresh install gets the same schema as an upgraded phone', () async {
    final db = AppDatabase(await verifier.startAt(2));
    await verifier.migrateAndValidate(db, 2);
    await db.close();
  });
}
