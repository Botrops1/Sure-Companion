import 'package:flutter/foundation.dart';

import '../../api/family_settings.dart';
import '../db/database_holder.dart';
import '../db/app_database.dart';

/// The family's settings as last downloaded (plan 5.1). Listeners are told
/// after every [save].
class FamilySettingsRepository extends ChangeNotifier {
  FamilySettingsRepository(this._holder);

  final DatabaseHolder _holder;

  /// `null` until the first download.
  Future<FamilySettings?> load() async {
    final db = await _holder.get();
    final rows = await db.select(db.familySettingsTable).get();
    if (rows.isEmpty) return null;
    final row = rows.first;
    return FamilySettings(
      id: row.familyId,
      name: row.name,
      currency: row.currency,
      locale: row.locale,
      dateFormat: row.dateFormat,
      timezone: row.timezone,
      monthStartDay: row.monthStartDay,
    );
  }

  Future<void> deleteAll() async {
    final db = await _holder.get();
    await db.delete(db.familySettingsTable).go();
    notifyListeners();
  }

  /// Keeps exactly one row: the family this phone is bound to.
  Future<void> save(FamilySettings family, DateTime fetchedAt) async {
    final db = await _holder.get();
    await db.transaction(() async {
      await db.delete(db.familySettingsTable).go();
      await db
          .into(db.familySettingsTable)
          .insert(
            FamilySettingsTableCompanion.insert(
              familyId: family.id,
              name: family.name,
              currency: family.currency,
              locale: family.locale,
              dateFormat: family.dateFormat,
              timezone: family.timezone,
              monthStartDay: family.monthStartDay,
              fetchedAt: fetchedAt,
            ),
          );
    });
    notifyListeners();
  }
}
