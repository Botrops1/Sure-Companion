import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../api/api_lookups.dart';
import '../../domain/category_order.dart';
import '../../domain/merchant.dart';
import '../../domain/note_suggestions.dart';
import '../../domain/tag.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';

/// Tags, merchants, the "most used" counts and the earlier notes, in the local
/// database (plan 5.1 and 5.4). Listeners are told after every change.
class LookupsRepository extends ChangeNotifier {
  LookupsRepository(this._holder, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final DatabaseHolder _holder;
  final Uuid _uuid;

  /// Keys in the `settings` table.
  static const String tagsFetchedAtKey = 'tags_fetched_at';
  static const String merchantsFetchedAtKey = 'merchants_fetched_at';
  static const String usageSeededAtKey = 'usage_seeded_at';
  static const String categorySortKey = 'category_sort';

  // ---- Tags ----------------------------------------------------------------

  /// Every tag, also the ones the server stopped listing and the ones made on
  /// this phone that the server does not have yet, sorted by name.
  Future<List<EntryTag>> loadTags() async {
    final db = await _holder.get();
    final rows = await db.select(db.tagsTable).get();
    final pending = await db.select(db.pendingTagsTable).get();
    final list = [
      for (final r in rows)
        EntryTag(
          id: r.id,
          name: r.name,
          color: r.color,
          goneOnServerAt: r.goneOnServerAt,
        ),
      for (final r in pending)
        EntryTag(id: r.id, name: r.name, color: r.color, isPending: true),
    ];
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  /// Makes a tag on the phone only (issue #61) and returns it. A name that a tag
  /// already has (ignoring case) returns that tag instead of making a second.
  /// Null if [typed] is empty.
  Future<EntryTag?> addPendingTag(String typed, DateTime now) async {
    final name = cleanTagName(typed);
    if (name == null) return null;
    final existing = tagNamed(await loadTags(), name);
    if (existing != null) return existing;
    final db = await _holder.get();
    final id = _uuid.v4();
    final color = tagColorFor(name);
    await db
        .into(db.pendingTagsTable)
        .insert(
          PendingTagsTableCompanion.insert(
            id: id,
            name: name,
            color: color,
            createdAt: now,
          ),
        );
    notifyListeners();
    return EntryTag(id: id, name: name, color: color, isPending: true);
  }

  /// The tags made on the phone that are among [ids].
  Future<List<EntryTag>> pendingTagsAmong(Iterable<String> ids) async {
    final wanted = ids.toSet();
    if (wanted.isEmpty) return const [];
    final db = await _holder.get();
    final rows = await db.select(db.pendingTagsTable).get();
    return [
      for (final r in rows)
        if (wanted.contains(r.id))
          EntryTag(id: r.id, name: r.name, color: r.color, isPending: true),
    ];
  }

  /// The server has the tag now: it joins the downloaded tags and every entry,
  /// draft and shortcut that used the local id uses the server's id, all in one
  /// transaction (so nothing ever points at an id that is gone).
  Future<void> pendingTagCreated(
    String localId,
    ApiTag created,
    DateTime now,
  ) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final fields = TagsTableCompanion(
        name: Value(created.name),
        color: Value(created.color),
        fetchedAt: Value(now),
        goneOnServerAt: const Value(null),
      );
      final known = await (db.select(
        db.tagsTable,
      )..where((t) => t.id.equals(created.id))).getSingleOrNull();
      if (known == null) {
        await db
            .into(db.tagsTable)
            .insert(fields.copyWith(id: Value(created.id)));
      } else {
        await (db.update(
          db.tagsTable,
        )..where((t) => t.id.equals(created.id))).write(fields);
      }
      String swap(String json) {
        final ids = [
          for (final id in (jsonDecode(json) as List).cast<String>())
            id == localId ? created.id : id,
        ];
        return jsonEncode(ids.toSet().toList());
      }

      final like = '%$localId%';
      for (final r in await (db.select(
        db.entriesTable,
      )..where((t) => t.tagIds.like(like))).get()) {
        await (db.update(db.entriesTable)
              ..where((t) => t.localId.equals(r.localId)))
            .write(EntriesTableCompanion(tagIds: Value(swap(r.tagIds))));
      }
      for (final r in await (db.select(
        db.draftsTable,
      )..where((t) => t.tagIds.like(like))).get()) {
        await (db.update(db.draftsTable)..where((t) => t.id.equals(r.id)))
            .write(DraftsTableCompanion(tagIds: Value(swap(r.tagIds))));
      }
      for (final r in await (db.select(
        db.shortcutsTable,
      )..where((t) => t.tagIds.like(like))).get()) {
        await (db.update(db.shortcutsTable)..where((t) => t.id.equals(r.id)))
            .write(ShortcutsTableCompanion(tagIds: Value(swap(r.tagIds))));
      }
      await (db.delete(
        db.pendingTagsTable,
      )..where((t) => t.id.equals(localId))).go();
    });
    notifyListeners();
  }

  Future<DateTime?> tagsFetchedAt() => _time(tagsFetchedAtKey);

  /// Applies a complete download in one transaction: new tags are added, known
  /// ones get the server's data, tags the server no longer lists are marked
  /// gone (not deleted: entries may point at them).
  Future<void> replaceTagsFromServer(
    List<ApiTag> fromServer,
    DateTime fetchedAt,
  ) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final known = {
        for (final r in await db.select(db.tagsTable).get()) r.id: r,
      };
      final listed = <String>{};
      for (final t in fromServer) {
        listed.add(t.id);
        final fields = TagsTableCompanion(
          name: Value(t.name),
          color: Value(t.color),
          fetchedAt: Value(fetchedAt),
          goneOnServerAt: const Value(null),
        );
        if (known.containsKey(t.id)) {
          await (db.update(
            db.tagsTable,
          )..where((r) => r.id.equals(t.id))).write(fields);
        } else {
          await db.into(db.tagsTable).insert(fields.copyWith(id: Value(t.id)));
        }
      }
      for (final r in known.values) {
        if (!listed.contains(r.id) && r.goneOnServerAt == null) {
          await (db.update(db.tagsTable)..where((t) => t.id.equals(r.id)))
              .write(TagsTableCompanion(goneOnServerAt: Value(fetchedAt)));
        }
      }
      await _setTime(db, tagsFetchedAtKey, fetchedAt);
    });
    notifyListeners();
  }

  // ---- Merchants -------------------------------------------------------------

  Future<List<EntryMerchant>> loadMerchants() async {
    final db = await _holder.get();
    final rows = await db.select(db.merchantsTable).get();
    final list = [
      for (final r in rows)
        EntryMerchant(
          id: r.id,
          name: r.name,
          type: r.type,
          goneOnServerAt: r.goneOnServerAt,
        ),
    ];
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<DateTime?> merchantsFetchedAt() => _time(merchantsFetchedAtKey);

  /// Like [replaceTagsFromServer], for merchants.
  Future<void> replaceMerchantsFromServer(
    List<ApiMerchant> fromServer,
    DateTime fetchedAt,
  ) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final known = {
        for (final r in await db.select(db.merchantsTable).get()) r.id: r,
      };
      final listed = <String>{};
      for (final m in fromServer) {
        listed.add(m.id);
        final fields = MerchantsTableCompanion(
          name: Value(m.name),
          type: Value(m.type),
          fetchedAt: Value(fetchedAt),
          goneOnServerAt: const Value(null),
        );
        if (known.containsKey(m.id)) {
          await (db.update(
            db.merchantsTable,
          )..where((r) => r.id.equals(m.id))).write(fields);
        } else {
          await db
              .into(db.merchantsTable)
              .insert(fields.copyWith(id: Value(m.id)));
        }
      }
      for (final r in known.values) {
        if (!listed.contains(r.id) && r.goneOnServerAt == null) {
          await (db.update(db.merchantsTable)..where((t) => t.id.equals(r.id)))
              .write(MerchantsTableCompanion(goneOnServerAt: Value(fetchedAt)));
        }
      }
      await _setTime(db, merchantsFetchedAtKey, fetchedAt);
    });
    notifyListeners();
  }

  /// A merchant the phone just made on the server (or found there by name).
  /// Adds it to the list at once, so it can be picked without another download.
  Future<void> addMerchant(ApiMerchant merchant, DateTime now) async {
    final db = await _holder.get();
    await db
        .into(db.merchantsTable)
        .insertOnConflictUpdate(
          MerchantsTableCompanion(
            id: Value(merchant.id),
            name: Value(merchant.name),
            type: Value(merchant.type),
            fetchedAt: Value(now),
            goneOnServerAt: const Value(null),
          ),
        );
    notifyListeners();
  }

  // ---- Most used categories and earlier notes ----------------------------------

  /// Use counts by category id.
  Future<Map<String, int>> loadCategoryUsage() async {
    final db = await _holder.get();
    final rows = await db.select(db.categoryUsageTable).get();
    return {for (final r in rows) r.categoryId: r.useCount90d};
  }

  /// The earlier notes, the most used first. At most [limit] (the most used
  /// ones), so the list stays small however long the phone is used.
  Future<List<NoteCandidate>> loadNotes({int limit = 2000}) async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.noteHistoryTable)
              ..orderBy([
                (t) => OrderingTerm.desc(t.useCount),
                (t) => OrderingTerm.desc(t.lastUsedAt),
              ])
              ..limit(limit))
            .get();
    return [
      for (final r in rows) NoteCandidate(r.noteText, r.useCount, r.lastUsedAt),
    ];
  }

  Future<DateTime?> usageSeededAt() => _time(usageSeededAtKey);

  /// The result of reading the last 90 days from the server (plan 8, "90-day
  /// seed"): the counts per category replace the old ones (so uses older than
  /// 90 days drop out), and every note is remembered with its count and last
  /// use. Notes that are not in the seed stay (earlier notes are the point).
  /// One database transaction.
  Future<void> replaceUsageFromSeed({
    required Map<String, int> categoryCounts,
    required Map<String, NoteCandidate> notes,
    required DateTime seededAt,
  }) async {
    final db = await _holder.get();
    await db.transaction(() async {
      await db.delete(db.categoryUsageTable).go();
      for (final e in categoryCounts.entries) {
        await db
            .into(db.categoryUsageTable)
            .insert(
              CategoryUsageTableCompanion.insert(
                categoryId: e.key,
                useCount90d: Value(e.value),
              ),
            );
      }
      for (final n in notes.values) {
        await db
            .into(db.noteHistoryTable)
            .insertOnConflictUpdate(
              NoteHistoryTableCompanion(
                noteText: Value(n.text),
                useCount: Value(n.useCount),
                lastUsedAt: Value(n.lastUsedAt),
              ),
            );
      }
      await _setTime(db, usageSeededAtKey, seededAt);
    });
    notifyListeners();
  }

  // ---- The category order setting ---------------------------------------------

  Future<CategorySort> categorySort() async {
    final db = await _holder.get();
    final row = await (db.select(
      db.settingsTable,
    )..where((t) => t.key.equals(categorySortKey))).getSingleOrNull();
    return CategorySort.fromDb(row?.value);
  }

  Future<void> setCategorySort(CategorySort sort) async {
    final db = await _holder.get();
    await db
        .into(db.settingsTable)
        .insertOnConflictUpdate(
          SettingsTableCompanion(
            key: const Value(categorySortKey),
            value: Value(sort.dbName),
          ),
        );
    notifyListeners();
  }

  /// Forgets everything downloaded or counted for the old family (a confirmed
  /// switch to another family). The category order setting is the user's own
  /// and stays.
  Future<void> deleteAll() async {
    final db = await _holder.get();
    await db.transaction(() async {
      await db.delete(db.tagsTable).go();
      await db.delete(db.merchantsTable).go();
      await db.delete(db.categoryUsageTable).go();
      await db.delete(db.noteHistoryTable).go();
      await (db.delete(db.settingsTable)..where(
            (t) => t.key.isIn([
              tagsFetchedAtKey,
              merchantsFetchedAtKey,
              usageSeededAtKey,
            ]),
          ))
          .go();
    });
    notifyListeners();
  }

  Future<DateTime?> _time(String key) async {
    final db = await _holder.get();
    final row = await (db.select(
      db.settingsTable,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row == null ? null : DateTime.tryParse(row.value);
  }

  Future<void> _setTime(AppDatabase db, String key, DateTime time) => db
      .into(db.settingsTable)
      .insertOnConflictUpdate(
        SettingsTableCompanion(
          key: Value(key),
          value: Value(time.toUtc().toIso8601String()),
        ),
      );
}
