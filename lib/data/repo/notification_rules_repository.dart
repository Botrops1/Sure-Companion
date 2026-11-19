import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entry.dart';
import '../../domain/notification_mask.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';

/// The watched apps and their masks (decision Q25). Local to this phone, never
/// sent anywhere. Listeners are told after every change.
class NotificationRulesRepository extends ChangeNotifier {
  NotificationRulesRepository(
    this._holder, {
    Uuid? uuid,
    DateTime Function()? clock,
  }) : _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now;

  final DatabaseHolder _holder;
  final Uuid _uuid;
  final DateTime Function() _clock;

  /// In the order they were added.
  Future<List<WatchedApp>> loadApps() async {
    final db = await _holder.get();
    final rows = await (db.select(
      db.notificationAppsTable,
    )..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).get();
    return [
      for (final r in rows)
        WatchedApp(
          package: r.package,
          label: r.label,
          reminderDrafts: r.reminderDrafts,
        ),
    ];
  }

  /// Every mask, each app's in their order.
  Future<List<NotificationMask>> loadMasks() async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.notificationMasksTable)..orderBy([
              (t) => OrderingTerm.asc(t.package),
              (t) => OrderingTerm.asc(t.position),
            ]))
            .get();
    return [for (final r in rows) _toMask(r)];
  }

  /// Adds an app to watch. An app already watched keeps its masks and switch.
  Future<void> addApp(String package, String label) async {
    final db = await _holder.get();
    await db
        .into(db.notificationAppsTable)
        .insert(
          NotificationAppsTableCompanion.insert(
            package: package,
            label: label,
            createdAt: _clock(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    notifyListeners();
  }

  /// Stops watching an app and removes its masks, in one transaction.
  Future<void> removeApp(String package) async {
    final db = await _holder.get();
    await db.transaction(() async {
      await (db.delete(
        db.notificationMasksTable,
      )..where((t) => t.package.equals(package))).go();
      await (db.delete(
        db.notificationAppsTable,
      )..where((t) => t.package.equals(package))).go();
    });
    notifyListeners();
  }

  Future<void> setReminderDrafts(String package, bool on) async {
    final db = await _holder.get();
    await (db.update(db.notificationAppsTable)
          ..where((t) => t.package.equals(package)))
        .write(NotificationAppsTableCompanion(reminderDrafts: Value(on)));
    notifyListeners();
  }

  /// Adds a mask at the end of [package]'s list and returns its id.
  Future<String> createMask(String package, NotificationMaskDraft draft) async {
    final db = await _holder.get();
    final id = _uuid.v4();
    await db.transaction(() async {
      final last = db.notificationMasksTable.position.max();
      final row =
          await (db.selectOnly(db.notificationMasksTable)
                ..addColumns([last])
                ..where(db.notificationMasksTable.package.equals(package)))
              .getSingle();
      final now = _clock();
      await db
          .into(db.notificationMasksTable)
          .insert(
            _companion(draft).copyWith(
              id: Value(id),
              package: Value(package),
              position: Value((row.read(last) ?? -1) + 1),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    });
    notifyListeners();
    return id;
  }

  /// False when the mask was deleted meanwhile.
  Future<bool> updateMask(String id, NotificationMaskDraft draft) async {
    final db = await _holder.get();
    final count =
        await (db.update(db.notificationMasksTable)
              ..where((t) => t.id.equals(id)))
            .write(_companion(draft).copyWith(updatedAt: Value(_clock())));
    notifyListeners();
    return count > 0;
  }

  Future<void> deleteMask(String id) async {
    final db = await _holder.get();
    await (db.delete(
      db.notificationMasksTable,
    )..where((t) => t.id.equals(id))).go();
    notifyListeners();
  }

  static NotificationMasksTableCompanion _companion(NotificationMaskDraft d) =>
      NotificationMasksTableCompanion(
        titlePattern: Value(_blankToNull(d.titlePattern)),
        textPattern: Value(_blankToNull(d.textPattern)),
        type: Value(
          d.type == EntryType.income
              ? EntryType.income.dbName
              : EntryType.expense.dbName,
        ),
        accountId: Value(d.accountId),
        categoryId: Value(d.categoryId),
      );

  static NotificationMask _toMask(NotificationMaskRow r) => NotificationMask(
    id: r.id,
    package: r.package,
    position: r.position,
    titlePattern: r.titlePattern,
    textPattern: r.textPattern,
    type: r.type == EntryType.income.dbName
        ? EntryType.income
        : EntryType.expense,
    accountId: r.accountId,
    categoryId: r.categoryId,
  );

  static String? _blankToNull(String? text) =>
      text == null || text.trim().isEmpty ? null : text.trim();
}
