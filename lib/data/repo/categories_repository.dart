import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../api/api_category.dart';
import '../../domain/category.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';

/// Categories in the local database (plan 5.1). Listeners are told after every
/// change.
class CategoriesRepository extends ChangeNotifier {
  CategoriesRepository(this._holder);

  final DatabaseHolder _holder;

  /// Every category, sorted by [EntryCategory.label] so children follow their
  /// parent. Includes categories the server stopped listing.
  Future<List<EntryCategory>> loadAll() async {
    final db = await _holder.get();
    final rows = await db.select(db.categoriesTable).get();
    final list = rows.map(_toCategory).toList();
    list.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    return list;
  }

  /// Key in the `settings` table: when the server last answered with the
  /// category list. Kept apart from the rows, so a family without any category
  /// is not downloaded again at every check.
  static const String fetchedAtKey = 'categories_fetched_at';

  /// When the server last answered with the category list. `null` before the
  /// first download.
  Future<DateTime?> lastUpdated() async {
    final db = await _holder.get();
    final row = await (db.select(
      db.settingsTable,
    )..where((t) => t.key.equals(fetchedAtKey))).getSingleOrNull();
    return row == null ? null : DateTime.tryParse(row.value);
  }

  /// Applies a complete download in one transaction: new categories are added,
  /// known ones get the server's data, categories the server no longer lists
  /// are marked gone (not deleted: entries may point at them).
  Future<void> replaceFromServer(
    List<ApiCategory> fromServer,
    DateTime fetchedAt,
  ) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final known = {
        for (final row in await db.select(db.categoriesTable).get())
          row.id: row,
      };
      final listed = <String>{};
      for (final c in fromServer) {
        listed.add(c.id);
        final fields = CategoriesTableCompanion(
          name: Value(c.name),
          color: Value(c.color),
          icon: Value(c.icon),
          parentId: Value(c.parentId),
          parentName: Value(c.parentName),
          fetchedAt: Value(fetchedAt),
          goneOnServerAt: const Value(null),
        );
        if (known.containsKey(c.id)) {
          await (db.update(
            db.categoriesTable,
          )..where((t) => t.id.equals(c.id))).write(fields);
        } else {
          await db
              .into(db.categoriesTable)
              .insert(fields.copyWith(id: Value(c.id)));
        }
      }
      for (final row in known.values) {
        if (!listed.contains(row.id) && row.goneOnServerAt == null) {
          await (db.update(
            db.categoriesTable,
          )..where((t) => t.id.equals(row.id))).write(
            CategoriesTableCompanion(goneOnServerAt: Value(fetchedAt)),
          );
        }
      }
      await db
          .into(db.settingsTable)
          .insertOnConflictUpdate(
            SettingsTableCompanion(
              key: const Value(fetchedAtKey),
              value: Value(fetchedAt.toUtc().toIso8601String()),
            ),
          );
    });
    notifyListeners();
  }

  /// Removes every category. For a confirmed switch to another family.
  Future<void> deleteAll() async {
    final db = await _holder.get();
    await db.transaction(() async {
      await db.delete(db.categoriesTable).go();
      await (db.delete(
        db.settingsTable,
      )..where((t) => t.key.equals(fetchedAtKey))).go();
    });
    notifyListeners();
  }

  EntryCategory _toCategory(CategoryRow r) => EntryCategory(
    id: r.id,
    name: r.name,
    color: r.color,
    icon: r.icon,
    parentId: r.parentId,
    parentName: r.parentName,
    goneOnServerAt: r.goneOnServerAt,
  );
}
