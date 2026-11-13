import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entry.dart';
import '../../domain/shortcut.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';

/// The user's shortcuts in the local database (plan 5.4, M8). They never go to
/// the server. Listeners are told after every change.
class ShortcutsRepository extends ChangeNotifier {
  ShortcutsRepository(this._holder, {Uuid? uuid, DateTime Function()? clock})
    : _uuid = uuid ?? const Uuid(),
      _clock = clock ?? DateTime.now;

  final DatabaseHolder _holder;
  final Uuid _uuid;
  final DateTime Function() _clock;

  /// In the user's order.
  Future<List<Shortcut>> loadAll() async {
    final db = await _holder.get();
    final rows = await (db.select(
      db.shortcutsTable,
    )..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
    return [for (final r in rows) _toShortcut(r)];
  }

  /// Adds a shortcut at the end of the list and returns its id.
  Future<String> create(ShortcutDraft draft) async {
    final db = await _holder.get();
    final id = _uuid.v4();
    await db.transaction(() async {
      final last = db.shortcutsTable.position.max();
      final row = await (db.selectOnly(
        db.shortcutsTable,
      )..addColumns([last])).getSingle();
      final next = (row.read(last) ?? -1) + 1;
      final now = _clock();
      await db
          .into(db.shortcutsTable)
          .insert(
            ShortcutsTableCompanion.insert(
              id: id,
              label: draft.label,
              position: Value(next),
              type: Value(draft.type.dbName),
              accountId: Value(draft.accountId),
              toAccountId: Value(draft.toAccountId),
              categoryId: Value(draft.categoryId),
              merchantId: Value(draft.merchantId),
              newMerchantName: Value(draft.newMerchantName),
              note: Value(draft.note),
              amountCents: Value(draft.amountCents),
              currency: Value(draft.currency),
              tagIds: Value(jsonEncode(draft.tagIds)),
              createdAt: now,
              updatedAt: now,
            ),
          );
    });
    notifyListeners();
    return id;
  }

  /// Replaces the content of shortcut [id] (its place in the list stays).
  /// Returns false when there is no such shortcut (deleted meanwhile).
  Future<bool> update(String id, ShortcutDraft draft) async {
    final db = await _holder.get();
    final count =
        await (db.update(
          db.shortcutsTable,
        )..where((t) => t.id.equals(id))).write(
          ShortcutsTableCompanion(
            label: Value(draft.label),
            type: Value(draft.type.dbName),
            accountId: Value(draft.accountId),
            toAccountId: Value(draft.toAccountId),
            categoryId: Value(draft.categoryId),
            merchantId: Value(draft.merchantId),
            newMerchantName: Value(draft.newMerchantName),
            note: Value(draft.note),
            amountCents: Value(draft.amountCents),
            currency: Value(draft.currency),
            tagIds: Value(jsonEncode(draft.tagIds)),
            updatedAt: Value(_clock()),
          ),
        );
    notifyListeners();
    return count > 0;
  }

  /// Removes a shortcut; the ones after it move up.
  Future<void> delete(String id) async {
    final db = await _holder.get();
    await db.transaction(() async {
      await (db.delete(db.shortcutsTable)..where((t) => t.id.equals(id))).go();
      await _writeOrder(db, await _ids(db));
    });
    notifyListeners();
  }

  /// Puts the shortcuts in the order of [orderedIds]. Ids that do not exist are
  /// ignored; shortcuts missing from the list follow at the end in their old
  /// order.
  Future<void> reorder(List<String> orderedIds) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final current = await _ids(db);
      final wanted = <String>{
        for (final id in orderedIds)
          if (current.contains(id)) id,
      }.toList();
      final rest = current.where((id) => !wanted.contains(id));
      await _writeOrder(db, [...wanted, ...rest]);
    });
    notifyListeners();
  }

  Future<List<String>> _ids(AppDatabase db) async {
    final rows = await (db.select(
      db.shortcutsTable,
    )..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
    return [for (final r in rows) r.id];
  }

  Future<void> _writeOrder(AppDatabase db, List<String> ids) async {
    for (var i = 0; i < ids.length; i++) {
      await (db.update(db.shortcutsTable)..where((t) => t.id.equals(ids[i])))
          .write(ShortcutsTableCompanion(position: Value(i)));
    }
  }

  Shortcut _toShortcut(ShortcutRow r) => Shortcut(
    id: r.id,
    label: r.label,
    position: r.position,
    type: EntryType.fromDb(r.type),
    accountId: r.accountId,
    toAccountId: r.toAccountId,
    categoryId: r.categoryId,
    merchantId: r.merchantId,
    newMerchantName: r.newMerchantName,
    note: r.note,
    amountCents: r.amountCents,
    currency: r.currency,
    tagIds: _decodeTags(r.tagIds),
  );

  static List<String> _decodeTags(String json) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is List) return [for (final t in decoded) t.toString()];
    } on FormatException {
      // Unreadable: treated as no tags.
    }
    return const [];
  }
}
