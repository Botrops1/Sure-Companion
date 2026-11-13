import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../db/database_holder.dart';

/// The `settings` key/value table (plan 5.4). Values are text.
class SettingsRepository {
  SettingsRepository(this._holder);

  final DatabaseHolder _holder;

  Future<String?> get(String key) async {
    final db = await _holder.get();
    final row = await (db.select(
      db.settingsTable,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<Map<String, String>> getAll() async {
    final db = await _holder.get();
    final rows = await db.select(db.settingsTable).get();
    return {for (final r in rows) r.key: r.value};
  }

  /// Writes all [values] in one database transaction. A `null` value deletes
  /// the key.
  Future<void> setAll(Map<String, String?> values) async {
    final db = await _holder.get();
    await db.transaction(() => _write(db, values));
  }

  Future<void> set(String key, String? value) => setAll({key: value});

  Future<void> _write(AppDatabase db, Map<String, String?> values) async {
    for (final entry in values.entries) {
      final value = entry.value;
      if (value == null) {
        await (db.delete(
          db.settingsTable,
        )..where((t) => t.key.equals(entry.key))).go();
      } else {
        await db
            .into(db.settingsTable)
            .insertOnConflictUpdate(
              SettingsTableCompanion(
                key: Value(entry.key),
                value: Value(value),
              ),
            );
      }
    }
  }
}
