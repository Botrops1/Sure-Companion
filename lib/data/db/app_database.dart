import 'package:drift/drift.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// The app's local database (plan 5). It is always opened encrypted, see
/// `database_opener.dart`.
///
/// Changing a table means: raise [schemaVersion], write the step in
/// [migration] `onUpgrade`, dump the new schema (`tool/dump_schema.sh`) and add
/// a migration test (CLAUDE.md).
@DriftDatabase(
  tables: [
    SettingsTable,
    FamilySettingsTable,
    AccountsTable,
    CategoriesTable,
    EntriesTable,
    TagsTable,
    MerchantsTable,
    CategoryUsageTable,
    NoteHistoryTable,
    ShortcutsTable,
    BudgetsTable,
    DiagnosticsTable,
    DraftsTable,
    NotificationAppsTable,
    NotificationMasksTable,
    PendingTagsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Version 1 = M2 (settings, family settings, accounts).
  /// Version 2 = M3 (categories, entries).
  /// Version 3 = M5 (`entries.external_id`, for moving a synced entry).
  /// Version 4 = M6 (tags, merchants, category usage, note history,
  /// `entries.new_merchant_name`).
  /// Version 5 = M8 (shortcuts).
  /// Version 6 = M8 (shortcuts: amount, currency, transfer account).
  /// Version 7 = issue #18 (budgets cache).
  /// Version 8 = issue #22 (diagnostics events).
  /// Version 9 = issue #42 (`accounts.show_on_home`).
  /// Version 10 = Q25 (drafts, watched notification apps and their masks).
  /// Version 11 = issue #61 (`pending_tags`: tags made on the phone).
  /// Version 12 = split entries (`entries.split_lines`, `entries.split_sent`).
  /// Version 13 = issue #69 (`drafts.account_split`, `drafts.category_split`).
  /// Version 14 = issue #106 (`entries.kind`, `entries.excluded`).
  @override
  int get schemaVersion => 14;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // One step per version. Never edit an old step: phones that are already
    // past it would not run it again.
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(categoriesTable);
        await m.createTable(entriesTable);
        // `createTable` does not create the indexes of the table.
        await m.createIndex(entriesSyncState);
        await m.createIndex(entriesDate);
      }
      // `createTable` above builds the table the way it looks *now*, so a phone
      // coming from version 1 already has this column. Only a phone that had
      // the version-2 table needs it added.
      if (from >= 2 && from < 3) {
        await m.addColumn(entriesTable, entriesTable.externalId);
      }
      if (from < 4) {
        await m.createTable(tagsTable);
        await m.createTable(merchantsTable);
        await m.createTable(categoryUsageTable);
        await m.createTable(noteHistoryTable);
        // A phone from version 2 or 3 has the entries table without this column;
        // one from version 1 has just got the new table (with the column) above.
        if (from >= 2) {
          await m.addColumn(entriesTable, entriesTable.newMerchantName);
        }
      }
      if (from < 5) {
        await m.createTable(shortcutsTable);
      }
      // `createTable` above builds the table the way it looks *now*, so only a
      // phone that had the version-5 table needs the new columns.
      if (from >= 5 && from < 6) {
        await m.addColumn(shortcutsTable, shortcutsTable.toAccountId);
        await m.addColumn(shortcutsTable, shortcutsTable.amountCents);
        await m.addColumn(shortcutsTable, shortcutsTable.currency);
      }
      if (from < 7) {
        await m.createTable(budgetsTable);
      }
      if (from < 8) {
        await m.createTable(diagnosticsTable);
      }
      // Every account that was chosen so far was shown on the home screen, so
      // the new column's default (true) keeps the home screen as it was.
      if (from < 9) {
        await m.addColumn(accountsTable, accountsTable.showOnHome);
      }
      if (from < 10) {
        await m.createTable(draftsTable);
        await m.createTable(notificationAppsTable);
        await m.createTable(notificationMasksTable);
      }
      // The two steps below look before they change anything. The unmerged split
      // branch of 22 November also used version 11, with the two split columns
      // and without `pending_tags`: a phone that ever ran that build is "at
      // version 11" but has a different table set, and a blind `addColumn` or
      // `createTable` would fail on it ("duplicate column") and keep the app
      // from opening its database.
      if (from < 12) {
        if (!await _tableExists('pending_tags')) {
          await m.createTable(pendingTagsTable);
        }
        // Only a phone that already had the entries table (version 2 or later)
        // needs the columns; `createTable` above builds the table the way it
        // looks now for a phone coming from version 1.
        if (from >= 2) {
          if (!await _columnExists('entries', 'split_lines')) {
            await m.addColumn(entriesTable, entriesTable.splitLines);
          }
          if (!await _columnExists('entries', 'split_sent')) {
            await m.addColumn(entriesTable, entriesTable.splitSent);
          }
        }
      }
      // Only a phone that already had the drafts table (version 10 or later)
      // needs the columns; `createTable` above builds it the way it looks now.
      if (from >= 10 && from < 13) {
        if (!await _columnExists('drafts', 'account_split')) {
          await m.addColumn(draftsTable, draftsTable.accountSplit);
        }
        if (!await _columnExists('drafts', 'category_split')) {
          await m.addColumn(draftsTable, draftsTable.categorySplit);
        }
      }
      // Only a phone that already had the entries table (version 2 or later)
      // needs the columns. Entries downloaded before get them at the next
      // download (the first one of each session reads the older months again).
      if (from >= 2 && from < 14) {
        if (!await _columnExists('entries', 'kind')) {
          await m.addColumn(entriesTable, entriesTable.kind);
        }
        if (!await _columnExists('entries', 'excluded')) {
          await m.addColumn(entriesTable, entriesTable.excluded);
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<bool> _tableExists(String name) async {
    final rows = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
      variables: [Variable.withString(name)],
    ).get();
    return rows.isNotEmpty;
  }

  Future<bool> _columnExists(String table, String column) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.any((r) => r.read<String>('name') == column);
  }
}
