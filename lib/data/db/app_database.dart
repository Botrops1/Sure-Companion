import 'package:drift/drift.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// The app's local database (plan 5). It is always opened encrypted, see
/// `database_opener.dart`.
///
/// Changing a table means: raise [schemaVersion], write the step in
/// [migration] `onUpgrade`, dump the new schema (`tool/dump_schema.sh`) and add
/// a migration test (CLAUDE.md).
@DriftDatabase(tables: [SettingsTable, FamilySettingsTable, AccountsTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Version 1 = M2 (settings, family settings, accounts).
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // No steps yet. Every later milestone that changes a table adds one here.
    onUpgrade: (m, from, to) async {},
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
