import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../domain/draft.dart';
import '../../domain/entry.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';

/// A draft that a notification capture turns into (decision Q25).
class CapturedDraft {
  const CapturedDraft({
    required this.captureId,
    required this.content,
    required this.sourceApp,
    required this.sourceText,
  });

  /// The capture's id, so it never makes two drafts.
  final String captureId;
  final DraftContent content;
  final String sourceApp;
  final String sourceText;
}

/// The drafts in the local database (plan "Drafts and payment notifications").
/// They never go to the server. Listeners are told after every change.
///
/// Turning a draft into an entry is done by `EntriesRepository.createLocal`
/// (with `removeDraftId`), so the entry and the draft's removal are one
/// transaction.
class DraftsRepository extends ChangeNotifier {
  DraftsRepository(this._holder, {Uuid? uuid, DateTime Function()? clock})
    : _uuid = uuid ?? const Uuid(),
      _clock = clock ?? DateTime.now;

  final DatabaseHolder _holder;
  final Uuid _uuid;
  final DateTime Function() _clock;

  /// Newest first.
  Future<List<Draft>> loadAll() async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.draftsTable)..orderBy([
              (t) => OrderingTerm.desc(t.createdAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
            .get();
    return [for (final r in rows) _toDraft(r)];
  }

  Future<Draft?> byId(String id) async {
    final db = await _holder.get();
    final row = await (db.select(
      db.draftsTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDraft(row);
  }

  /// Saves a draft from the entry form and returns its id. Returns only after
  /// the data is in the database.
  Future<String> create(DraftContent content) async {
    final db = await _holder.get();
    final id = _uuid.v4();
    final now = _clock();
    await db
        .into(db.draftsTable)
        .insert(
          _companion(content).copyWith(
            id: Value(id),
            origin: Value(DraftOrigin.form.dbName),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    notifyListeners();
    return id;
  }

  /// Replaces the content of draft [id]. Its origin and notification text stay.
  /// False when there is no such draft (deleted meanwhile).
  Future<bool> update(String id, DraftContent content) async {
    final db = await _holder.get();
    final count =
        await (db.update(db.draftsTable)..where((t) => t.id.equals(id))).write(
          _companion(content).copyWith(updatedAt: Value(_clock())),
        );
    notifyListeners();
    return count > 0;
  }

  Future<void> delete(String id) async {
    final db = await _holder.get();
    await (db.delete(db.draftsTable)..where((t) => t.id.equals(id))).go();
    notifyListeners();
  }

  /// Saves the drafts made from notification captures in ONE transaction.
  /// A capture that already made a draft is skipped, so taking the same
  /// capture twice (a crash before the capture file was deleted) never makes a
  /// second draft. Returns how many drafts were added.
  Future<int> addCaptured(List<CapturedDraft> drafts) async {
    if (drafts.isEmpty) return 0;
    final db = await _holder.get();
    var added = 0;
    await db.transaction(() async {
      final ids = [for (final d in drafts) d.captureId];
      final known = {
        for (final r in await (db.select(
          db.draftsTable,
        )..where((t) => t.captureId.isIn(ids))).get())
          r.captureId,
      };
      final now = _clock();
      for (final d in drafts) {
        if (!known.add(d.captureId)) continue;
        await db
            .into(db.draftsTable)
            .insert(
              _companion(d.content).copyWith(
                id: Value(_uuid.v4()),
                origin: Value(DraftOrigin.notification.dbName),
                sourceApp: Value(d.sourceApp),
                sourceText: Value(clipSourceText(d.sourceText)),
                captureId: Value(d.captureId),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
        added++;
      }
    });
    if (added > 0) notifyListeners();
    return added;
  }

  /// The notification texts of the current drafts of [package], newest first:
  /// examples for the mask editor's test box.
  Future<List<String>> sourceTextsOf(String package, {int limit = 5}) async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.draftsTable)
              ..where(
                (t) => t.sourceApp.equals(package) & t.sourceText.isNotNull(),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
              ..limit(limit))
            .get();
    return [for (final r in rows) r.sourceText!];
  }

  static DraftsTableCompanion _companion(DraftContent c) =>
      DraftsTableCompanion(
        type: Value(c.type.dbName),
        accountId: Value(c.accountId),
        toAccountId: Value(c.type.isTransfer ? c.toAccountId : null),
        amountCents: Value(c.amountCents),
        currency: Value(c.currency),
        date: Value(c.date),
        categoryId: Value(c.type.isTransfer ? null : c.categoryId),
        merchantId: Value(c.type.isTransfer ? null : c.merchantId),
        newMerchantName: Value(c.type.isTransfer ? null : c.newMerchantName),
        note: Value(c.note),
        tagIds: Value(
          jsonEncode(c.type.isTransfer ? const <String>[] : c.tagIds),
        ),
        accountSplit: Value(
          c.type.isTransfer || c.accountSplit == null
              ? null
              : DraftSplitPart.encode(c.accountSplit!, 'account_id'),
        ),
        categorySplit: Value(
          c.type.isTransfer || c.categorySplit == null
              ? null
              : DraftSplitPart.encode(c.categorySplit!, 'category_id'),
        ),
      );

  Draft _toDraft(DraftRow r) {
    final cents = r.amountCents;
    final currency = r.currency;
    final hasAmount = cents != null && currency != null;
    return Draft(
      id: r.id,
      origin: DraftOrigin.fromDb(r.origin),
      sourceApp: r.sourceApp,
      sourceText: r.sourceText,
      createdAt: r.createdAt,
      content: DraftContent(
        type: _type(r.type),
        date: r.date,
        accountId: r.accountId,
        toAccountId: r.toAccountId,
        amountCents: hasAmount ? cents : null,
        currency: hasAmount ? currency : null,
        categoryId: r.categoryId,
        merchantId: r.merchantId,
        newMerchantName: r.newMerchantName,
        note: r.note,
        tagIds: _decodeTags(r.tagIds),
        accountSplit: DraftSplitPart.decode(r.accountSplit, 'account_id'),
        categorySplit: DraftSplitPart.decode(r.categorySplit, 'category_id'),
      ),
    );
  }

  static EntryType _type(String text) {
    for (final t in EntryType.values) {
      if (t.dbName == text && t != EntryType.transferIn) return t;
    }
    return EntryType.expense;
  }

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
