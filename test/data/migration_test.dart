import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/db/app_database.dart';

import '../generated_migrations/schema.dart';

/// Proves that a phone that has an older database gets the newer tables and
/// columns without losing anything, and that the result is exactly the schema in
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
    await verifier.migrateAndValidate(db, 14);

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
    expect(entry.externalId, isNull);
    expect((await db.select(db.categoriesTable).get()).single.name, 'Food');
    expect(entry.newMerchantName, isNull);
    // The M6 tables are there too (a phone can skip versions).
    expect(await db.select(db.tagsTable).get(), isEmpty);
    expect(await db.select(db.merchantsTable).get(), isEmpty);
    await db.close();
  });

  test('v2 to v3 keeps the entries and adds an empty external_id', () async {
    final schema = await verifier.schemaAt(2);

    // What an M3 or M4 phone holds: a waiting entry and a synced one.
    schema.rawDatabase.execute(
      'INSERT INTO entries (local_id, server_id, type, account_id, '
      'amount_cents, currency, date, name, origin, sync_state, attempt, '
      'attempted_account_id, attempt_count, tag_ids, created_at, updated_at) '
      "VALUES ('e-1', NULL, 'expense', 'acc-1', 1250, 'EUR', '2026-11-13', "
      "'Bread', 'phone', 'pending_create', 'unknown', 'acc-1', 0, '[]', "
      '1700000000, 1700000000), '
      "('e-2', 'tx-9', 'income', 'acc-1', 5000, 'EUR', '2026-11-12', "
      "'Pay', 'phone', 'synced', 'none', NULL, 0, '[]', 1700000000, "
      '1700000000)',
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    final rows = await db.select(db.entriesTable).get();
    expect(rows, hasLength(2));
    final waiting = rows.firstWhere((r) => r.localId == 'e-1');
    expect(waiting.syncState, 'pending_create');
    expect(waiting.attempt, 'unknown');
    expect(waiting.attemptedAccountId, 'acc-1');
    expect(waiting.amountCents, 1250);
    expect(waiting.externalId, isNull);
    final synced = rows.firstWhere((r) => r.localId == 'e-2');
    expect(synced.serverId, 'tx-9');
    expect(synced.externalId, isNull);

    // The new column can be written.
    await (db.update(db.entriesTable)..where((t) => t.localId.equals('e-1')))
        .write(const EntriesTableCompanion(externalId: Value('fresh-id')));
    final changed = await (db.select(
      db.entriesTable,
    )..where((t) => t.localId.equals('e-1'))).getSingle();
    expect(changed.externalId, 'fresh-id');
    await db.close();
  });

  test('v3 to v4 keeps entries and adds tags, merchants and usage', () async {
    final schema = await verifier.schemaAt(3);

    // What an M5 phone holds: a synced entry with a tag the web app set, and a
    // category.
    schema.rawDatabase.execute(
      'INSERT INTO entries (local_id, server_id, type, account_id, '
      'amount_cents, currency, date, name, origin, sync_state, attempt, '
      'attempt_count, tag_ids, created_at, updated_at) '
      "VALUES ('e-1', 'tx-1', 'expense', 'acc-1', 1250, 'EUR', '2026-11-13', "
      "'Bread', 'server', 'synced', 'none', 0, '[\"tag-1\"]', 1700000000, "
      '1700000000)',
    );
    schema.rawDatabase.execute(
      "INSERT INTO categories (id, name, fetched_at) VALUES ('cat-1', 'Food', "
      '1700000000)',
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    final entry = (await db.select(db.entriesTable).get()).single;
    expect(entry.tagIds, '["tag-1"]');
    expect(entry.serverId, 'tx-1');
    expect(entry.newMerchantName, isNull);
    expect((await db.select(db.categoriesTable).get()).single.name, 'Food');

    // The new tables can be written.
    final now = DateTime.utc(2026, 11, 13);
    await db
        .into(db.tagsTable)
        .insert(
          TagsTableCompanion.insert(id: 't', name: 'Trip', fetchedAt: now),
        );
    await db
        .into(db.merchantsTable)
        .insert(
          MerchantsTableCompanion.insert(
            id: 'm',
            name: 'Bakery',
            fetchedAt: now,
          ),
        );
    await db
        .into(db.categoryUsageTable)
        .insert(CategoryUsageTableCompanion.insert(categoryId: 'cat-1'));
    await db
        .into(db.noteHistoryTable)
        .insert(
          NoteHistoryTableCompanion.insert(noteText: 'Bread', lastUsedAt: now),
        );
    expect(
      (await db.select(db.categoryUsageTable).get()).single.useCount90d,
      0,
    );
    expect((await db.select(db.noteHistoryTable).get()).single.useCount, 1);
    await (db.update(db.entriesTable)..where((t) => t.localId.equals('e-1')))
        .write(const EntriesTableCompanion(newMerchantName: Value('New Shop')));
    expect(
      (await db.select(db.entriesTable).get()).single.newMerchantName,
      'New Shop',
    );
    await db.close();
  });

  test('v4 to v5 keeps everything and adds an empty shortcuts table', () async {
    final schema = await verifier.schemaAt(4);

    // What an M6 or M7 phone holds: an account, an entry and a tag.
    schema.rawDatabase.execute(
      'INSERT INTO accounts (id, name, account_type, currency, status, '
      'balance_cents, fetched_at, selected, sort_order) VALUES '
      "('acc-1', 'Test Wallet', 'depository', 'EUR', 'active', 1250, "
      '1700000000, 1, 0)',
    );
    schema.rawDatabase.execute(
      'INSERT INTO entries (local_id, type, account_id, amount_cents, '
      'currency, date, name, origin, sync_state, attempt, attempt_count, '
      "tag_ids, created_at, updated_at) VALUES ('e-1', 'expense', 'acc-1', "
      "1250, 'EUR', '2026-11-13', 'Bread', 'phone', 'pending_create', 'none', "
      "0, '[]', 1700000000, 1700000000)",
    );
    schema.rawDatabase.execute(
      "INSERT INTO tags (id, name, fetched_at) VALUES ('t-1', 'Trip', "
      '1700000000)',
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    // Nothing of the old data changed.
    expect(
      (await db.select(db.accountsTable).get()).single.name,
      'Test Wallet',
    );
    final entry = (await db.select(db.entriesTable).get()).single;
    expect(entry.syncState, 'pending_create');
    expect(entry.amountCents, 1250);
    expect((await db.select(db.tagsTable).get()).single.name, 'Trip');

    // The new table starts empty and can be written, with its defaults.
    expect(await db.select(db.shortcutsTable).get(), isEmpty);
    final now = DateTime.utc(2026, 11, 13);
    await db
        .into(db.shortcutsTable)
        .insert(
          ShortcutsTableCompanion.insert(
            id: 's-1',
            label: 'Bakery',
            createdAt: now,
            updatedAt: now,
          ),
        );
    final shortcut = (await db.select(db.shortcutsTable).get()).single;
    expect(shortcut.type, 'expense');
    expect(shortcut.position, 0);
    expect(shortcut.tagIds, '[]');
    expect(shortcut.accountId, isNull);
    expect(shortcut.categoryId, isNull);
    expect(shortcut.merchantId, isNull);
    expect(shortcut.newMerchantName, isNull);
    expect(shortcut.note, isNull);
    await db.close();
  });

  test('v5 to v6 keeps the shortcuts and adds amount, currency and the '
      'transfer account', () async {
    final schema = await verifier.schemaAt(5);

    // What the phone of the M8 first version holds: two shortcuts.
    schema.rawDatabase.execute(
      'INSERT INTO shortcuts (id, label, position, type, account_id, '
      'category_id, merchant_id, note, tag_ids, created_at, updated_at) '
      "VALUES ('s-1', 'Bakery', 0, 'expense', 'acc-1', 'cat-1', 'm-1', "
      "'Bread', '[\"t-1\"]', 1700000000, 1700000000), "
      "('s-2', 'Pay day', 1, 'income', NULL, NULL, NULL, NULL, '[]', "
      '1700000000, 1700000000)',
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    final rows = await (db.select(
      db.shortcutsTable,
    )..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
    expect(rows, hasLength(2));
    expect(rows[0].label, 'Bakery');
    expect(rows[0].accountId, 'acc-1');
    expect(rows[0].categoryId, 'cat-1');
    expect(rows[0].merchantId, 'm-1');
    expect(rows[0].note, 'Bread');
    expect(rows[0].tagIds, '["t-1"]');
    expect(rows[1].type, 'income');
    // The new columns start empty: nothing changes for an old shortcut.
    for (final r in rows) {
      expect(r.toAccountId, isNull);
      expect(r.amountCents, isNull);
      expect(r.currency, isNull);
    }

    // They can be written.
    await (db.update(
      db.shortcutsTable,
    )..where((t) => t.id.equals('s-1'))).write(
      const ShortcutsTableCompanion(
        type: Value('transfer_out'),
        toAccountId: Value('acc-2'),
        amountCents: Value(1250),
        currency: Value('EUR'),
      ),
    );
    final changed = await (db.select(
      db.shortcutsTable,
    )..where((t) => t.id.equals('s-1'))).getSingle();
    expect(changed.toAccountId, 'acc-2');
    expect(changed.amountCents, 1250);
    expect(changed.currency, 'EUR');
    await db.close();
  });

  test(
    'v6 to v7 keeps everything and adds the empty budgets cache (issue #18)',
    () async {
      final schema = await verifier.schemaAt(6);
      schema.rawDatabase.execute(
        "INSERT INTO settings (key, value) VALUES ('last_used', 'x')",
      );
      schema.rawDatabase.execute(
        'INSERT INTO categories (id, name, fetched_at) '
        "VALUES ('cat-1', 'Food', 1700000000)",
      );
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 14);

      // Old data is still there; the new table starts empty and can be used.
      expect((await db.select(db.settingsTable).get()).single.value, 'x');
      expect((await db.select(db.categoriesTable).get()).single.name, 'Food');
      expect(await db.select(db.budgetsTable).get(), isEmpty);
      await db
          .into(db.budgetsTable)
          .insert(
            BudgetsTableCompanion.insert(
              periodStart: '2026-11-01',
              categoryId: 'cat-1',
              currency: 'EUR',
              availableCents: -250,
              fetchedAt: DateTime.utc(2026, 11, 13),
            ),
          );
      final row = (await db.select(db.budgetsTable).get()).single;
      expect(row.availableCents, -250);
      expect(row.parentId, isNull);
      await db.close();
    },
  );

  test('v7 to v8 keeps everything and adds the empty diagnostics table (issue #22)', () async {
    final schema = await verifier.schemaAt(7);
    schema.rawDatabase.execute(
      "INSERT INTO settings (key, value) VALUES ('last_used', 'x')",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    expect((await db.select(db.settingsTable).get()).single.value, 'x');
    expect(await db.select(db.diagnosticsTable).get(), isEmpty);
    await db
        .into(db.diagnosticsTable)
        .insert(
          DiagnosticsTableCompanion.insert(
            time: DateTime.utc(2026, 11, 15),
            event: 'syncDone',
            count: const Value(3),
          ),
        );
    final row = (await db.select(db.diagnosticsTable).get()).single;
    expect(row.event, 'syncDone');
    expect(row.count, 3);
    expect(row.method, isNull);
    await db.close();
  });

  test(
    'v8 to v9: accounts that were chosen stay on the home screen (issue #42)',
    () async {
      final schema = await verifier.schemaAt(8);
      // A chosen account, a chosen one, and an account that was never chosen.
      schema.rawDatabase.execute(
        'INSERT INTO accounts (id, name, account_type, currency, status, '
        'balance_cents, fetched_at, selected, sort_order) VALUES '
        "('acc-1', 'Test Wallet', 'depository', 'EUR', 'active', 1250, "
        "1700000000, 1, 0), "
        "('acc-2', 'Test Savings', 'depository', 'EUR', 'active', 500, "
        "1700000000, 1, 1), "
        "('acc-3', 'Test Card', 'credit_card', 'EUR', 'active', 0, "
        '1700000000, 0, 0)',
      );
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 14);

      final rows = {
        for (final r in await db.select(db.accountsTable).get()) r.id: r,
      };
      expect(rows['acc-1']!.selected, isTrue);
      expect(
        rows['acc-1']!.showOnHome,
        isTrue,
        reason: 'the home is unchanged',
      );
      expect(rows['acc-2']!.showOnHome, isTrue);
      expect(rows['acc-2']!.sortOrder, 1);
      expect(rows['acc-1']!.balanceCents, 1250);
      expect(rows['acc-3']!.selected, isFalse);
      await db.close();
    },
  );

  test('v9 to v10 keeps everything and adds empty drafts, watched apps and '
      'masks (Q25)', () async {
    final schema = await verifier.schemaAt(9);
    schema.rawDatabase.execute(
      'INSERT INTO shortcuts (id, label, position, type, tag_ids, '
      "created_at, updated_at) VALUES ('s-1', 'Bakery', 0, 'expense', "
      "'[]', 1700000000, 1700000000)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    expect((await db.select(db.shortcutsTable).get()).single.label, 'Bakery');
    expect(await db.select(db.draftsTable).get(), isEmpty);
    expect(await db.select(db.notificationAppsTable).get(), isEmpty);
    expect(await db.select(db.notificationMasksTable).get(), isEmpty);

    // The new tables work, with their defaults.
    final now = DateTime.utc(2026, 11, 18);
    await db
        .into(db.draftsTable)
        .insert(
          DraftsTableCompanion.insert(
            id: 'd-1',
            date: '2026-11-18',
            origin: 'notification',
            captureId: const Value('c-1'),
            createdAt: now,
            updatedAt: now,
          ),
        );
    final draft = (await db.select(db.draftsTable).get()).single;
    expect(draft.type, 'expense');
    expect(draft.tagIds, '[]');
    expect(draft.amountCents, isNull);
    // One capture never makes two drafts.
    await expectLater(
      db
          .into(db.draftsTable)
          .insert(
            DraftsTableCompanion.insert(
              id: 'd-2',
              date: '2026-11-18',
              origin: 'notification',
              captureId: const Value('c-1'),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      throwsA(anything),
    );
    await db
        .into(db.notificationAppsTable)
        .insert(
          NotificationAppsTableCompanion.insert(
            package: 'com.example.testbank',
            label: 'Test Bank',
            createdAt: now,
          ),
        );
    expect(
      (await db.select(db.notificationAppsTable).get()).single.reminderDrafts,
      isTrue,
    );
    await db.close();
  });

  test('v10 to v11 keeps everything and adds the pending tags table', () async {
    final schema = await verifier.schemaAt(10);
    final now = DateTime.utc(2026, 11, 26).millisecondsSinceEpoch ~/ 1000;
    schema.rawDatabase.execute(
      'INSERT INTO tags (id, name, color, fetched_at) VALUES '
      "('t1', 'Holiday', '#3b82f6', $now)",
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    // Old data is still there.
    expect((await db.select(db.tagsTable).get()).single.name, 'Holiday');

    // The new table works.
    expect(await db.select(db.pendingTagsTable).get(), isEmpty);
    await db
        .into(db.pendingTagsTable)
        .insert(
          PendingTagsTableCompanion.insert(
            id: 'local-1',
            name: 'Gift',
            color: '#4da568',
            createdAt: DateTime.utc(2026, 11, 26),
          ),
        );
    expect((await db.select(db.pendingTagsTable).get()).single.name, 'Gift');
    await db.close();
  });

  test('v11 to v12 keeps the entries and adds the split columns', () async {
    final schema = await verifier.schemaAt(11);

    // What a phone before splits holds: a waiting entry and a synced one.
    schema.rawDatabase.execute(
      'INSERT INTO entries (local_id, server_id, type, account_id, '
      'amount_cents, currency, date, name, origin, sync_state, attempt, '
      'attempt_count, tag_ids, created_at, updated_at) '
      "VALUES ('e-1', NULL, 'expense', 'acc-1', 1250, 'EUR', '2026-11-13', "
      "'Bread', 'phone', 'pending_create', 'none', 0, '[]', 1700000000, "
      '1700000000), '
      "('e-2', 'tx-9', 'income', 'acc-1', 5000, 'EUR', '2026-11-12', "
      "'Pay', 'server', 'synced', 'none', 0, '[]', 1700000000, 1700000000)",
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    // Nothing was lost, and no old entry looks split.
    final rows = await db.select(db.entriesTable).get();
    expect(rows, hasLength(2));
    for (final row in rows) {
      expect(row.splitLines, isNull);
      expect(row.splitSent, isFalse);
    }
    expect(rows.firstWhere((r) => r.localId == 'e-1').amountCents, 1250);

    // The new columns can be written.
    await (db.update(
      db.entriesTable,
    )..where((t) => t.localId.equals('e-1'))).write(
      const EntriesTableCompanion(
        splitLines: Value(
          '[{"category_id":"c-1","amount_cents":1000},'
          '{"category_id":"c-2","amount_cents":250}]',
        ),
        splitSent: Value(true),
      ),
    );
    final changed = await (db.select(
      db.entriesTable,
    )..where((t) => t.localId.equals('e-1'))).getSingle();
    expect(changed.splitLines, contains('c-2'));
    expect(changed.splitSent, isTrue);
    await db.close();
  });

  test('a phone whose version 11 database came from the old split branch '
      '(split columns already there, no pending_tags table) still upgrades', () async {
    // The unmerged split branch of 22 November also used version 11, with the
    // two split columns and without `pending_tags`. A phone that ever ran that
    // build has such a database, and Android thinks it is already at version 11.
    final schema = await verifier.schemaAt(11);
    schema.rawDatabase.execute('DROP TABLE pending_tags');
    schema.rawDatabase.execute(
      'ALTER TABLE entries ADD COLUMN split_lines TEXT',
    );
    schema.rawDatabase.execute(
      'ALTER TABLE entries ADD COLUMN split_sent INTEGER NOT NULL DEFAULT 0 '
      'CHECK (split_sent IN (0, 1))',
    );
    schema.rawDatabase.execute(
      'INSERT INTO entries (local_id, server_id, type, account_id, '
      'amount_cents, currency, date, name, origin, sync_state, attempt, '
      'attempt_count, tag_ids, split_lines, created_at, updated_at) '
      "VALUES ('e-1', NULL, 'expense', 'acc-1', 1250, 'EUR', '2026-11-13', "
      "'Bread', 'phone', 'pending_create', 'none', 0, '[]', "
      '\'[{"category_id":"c-1","amount_cents":1250}]\', 1700000000, 1700000000)',
    );

    final db = AppDatabase(schema.newConnection());
    // The same first query the app's opener runs; it runs the upgrade.
    await db.customSelect('SELECT count(*) FROM sqlite_master').get();

    // Nothing was lost, including a split recorded by the old build.
    final row = (await db.select(db.entriesTable).get()).single;
    expect(row.amountCents, 1250);
    expect(row.splitLines, contains('c-1'));
    // The table the old build lacked is there and works.
    expect(await db.select(db.pendingTagsTable).get(), isEmpty);
    await db.close();
  });

  test('v12 to v13 keeps the drafts and adds empty account and '
      'category splits (issue #69)', () async {
    final schema = await verifier.schemaAt(12);
    schema.rawDatabase.execute(
      'INSERT INTO drafts (id, type, account_id, amount_cents, currency, date, '
      'tag_ids, origin, created_at, updated_at) '
      "VALUES ('d-1', 'expense', 'acc-1', 1250, 'EUR', '2026-11-13', '[]', "
      "'form', 1700000000, 1700000000)",
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    final row = (await db.select(db.draftsTable).get()).single;
    expect(row.amountCents, 1250);
    expect(row.accountSplit, isNull, reason: 'an old draft is not split');
    expect(row.categorySplit, isNull);

    // The new column can be written.
    await (db.update(db.draftsTable)..where((t) => t.id.equals('d-1'))).write(
      const DraftsTableCompanion(
        accountSplit: Value(
          '[{"account_id":"acc-1","amount_cents":1000,"currency":"EUR"},'
          '{"account_id":"acc-2"}]',
        ),
        categorySplit: Value('[{"category_id":"c-1"},{"category_id":"c-2"}]'),
      ),
    );
    final changed = (await db.select(db.draftsTable).get()).single;
    expect(changed.accountSplit, contains('acc-2'));
    expect(changed.categorySplit, contains('c-2'));
    await db.close();
  });

  test('v13 to v14 keeps the entries and adds an empty kind and an '
      'excluded mark that is off (issue #106)', () async {
    final schema = await verifier.schemaAt(13);
    schema.rawDatabase.execute(
      'INSERT INTO entries (local_id, server_id, type, account_id, '
      'amount_cents, currency, date, name, origin, sync_state, attempt, '
      'attempt_count, tag_ids, split_sent, created_at, updated_at) '
      "VALUES ('e-1', NULL, 'expense', 'acc-1', 1250, 'EUR', '2026-11-13', "
      "'Bread', 'phone', 'pending_create', 'none', 0, '[]', 0, 1700000000, "
      '1700000000), '
      "('e-2', 'tx-9', 'expense', 'acc-1', 5000, 'EUR', '2026-11-12', "
      "'Loan', 'server', 'synced', 'none', 0, '[]', 0, 1700000000, 1700000000)",
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);

    final rows = await db.select(db.entriesTable).get();
    expect(rows, hasLength(2));
    for (final row in rows) {
      expect(row.kind, isNull, reason: 'filled by the next download');
      expect(row.excluded, isFalse);
    }
    expect(rows.firstWhere((r) => r.localId == 'e-2').amountCents, 5000);

    // The new columns can be written.
    await (db.update(
      db.entriesTable,
    )..where((t) => t.localId.equals('e-2'))).write(
      const EntriesTableCompanion(
        kind: Value('loan_payment'),
        excluded: Value(true),
      ),
    );
    final changed = await (db.select(
      db.entriesTable,
    )..where((t) => t.localId.equals('e-2'))).getSingle();
    expect(changed.kind, 'loan_payment');
    expect(changed.excluded, isTrue);
    await db.close();
  });

  test('a fresh install gets the same schema as an upgraded phone', () async {
    final db = AppDatabase(await verifier.startAt(14));
    await verifier.migrateAndValidate(db, 14);
    await db.close();
  });
}
