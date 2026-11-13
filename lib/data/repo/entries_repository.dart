import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../api/api_transaction.dart';
import '../../domain/entry.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';

/// Entries in the local database (plan 5.2). Listeners are told after every
/// change.
///
/// Every method that changes a row is one database transaction. The send
/// results are recorded in small steps (`markInFlight`, then one of the
/// others) so a crash in the middle never loses the entry (plan 6.4 rule 1).
class EntriesRepository extends ChangeNotifier {
  EntriesRepository(this._holder, {Uuid? uuid, DateTime Function()? clock})
    : _uuid = uuid ?? const Uuid(),
      _clock = clock ?? DateTime.now;

  final DatabaseHolder _holder;
  final Uuid _uuid;
  final DateTime Function() _clock;

  /// Key in the `settings` table: the account of the last saved entry. The
  /// form starts with it.
  static const String lastUsedAccountKey = 'last_used_account_id';

  /// Saves a new entry on the phone as `pending_create`, together with "this
  /// was the last used account", in one transaction. Returns only after the
  /// data is in the database: the screen may say "Saved" afterwards, not
  /// before (CLAUDE.md, plan 6.4 rule 1).
  Future<Entry> createLocal(EntryDraft draft) async {
    final db = await _holder.get();
    final now = _clock();
    final localId = _uuid.v4();
    await db.transaction(() async {
      await db
          .into(db.entriesTable)
          .insert(
            EntriesTableCompanion.insert(
              localId: localId,
              type: draft.type.dbName,
              accountId: draft.accountId,
              amountCents: draft.amountCents,
              currency: draft.currency,
              date: draft.date,
              categoryId: Value(draft.categoryId),
              name: draft.name,
              origin: 'phone',
              syncState: SyncState.pendingCreate.dbName,
              unsyncedSince: Value(now),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.settingsTable)
          .insertOnConflictUpdate(
            SettingsTableCompanion(
              key: const Value(lastUsedAccountKey),
              value: Value(draft.accountId),
            ),
          );
    });
    notifyListeners();
    return (await byId(localId))!;
  }

  Future<Entry?> byId(String localId) async {
    final db = await _holder.get();
    final row = await (db.select(
      db.entriesTable,
    )..where((t) => t.localId.equals(localId))).getSingleOrNull();
    return row == null ? null : _toEntry(row);
  }

  /// Entries that the server does not have in their current form, oldest first.
  Future<List<Entry>> loadNotSynced() async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.entriesTable)
              ..where((t) => t.syncState.equals(SyncState.synced.dbName).not())
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    return rows.map(_toEntry).toList();
  }

  Future<int> countNotSynced() async {
    final db = await _holder.get();
    final count = db.entriesTable.localId.count();
    final row =
        await (db.selectOnly(db.entriesTable)
              ..addColumns([count])
              ..where(
                db.entriesTable.syncState.equals(SyncState.synced.dbName).not(),
              ))
            .getSingle();
    return row.read(count) ?? 0;
  }

  Future<String?> lastUsedAccountId() async {
    final db = await _holder.get();
    final row = await (db.select(
      db.settingsTable,
    )..where((t) => t.key.equals(lastUsedAccountKey))).getSingleOrNull();
    return row?.value;
  }

  /// A request for this entry is about to leave the phone. Remembers which
  /// account it goes to (plan 6.4 rule 3).
  Future<void> markInFlight(String localId, String accountId) => _update(
    localId,
    (e) => EntriesTableCompanion(
      attempt: Value(SendAttempt.inFlight.dbName),
      attemptedAccountId: Value(accountId),
      attemptCount: Value(e.attemptCount + 1),
      lastAttemptAt: Value(_clock()),
    ),
  );

  /// Nothing was created on the server: no request left the phone, or the
  /// server clearly refused it (not logged in, no permission, busy). The entry
  /// stays `pending_create`.
  Future<void> markNotSent(String localId, String code) => _update(
    localId,
    (_) => EntriesTableCompanion(
      attempt: Value(SendAttempt.none.dbName),
      lastError: Value(code),
    ),
  );

  /// A request was sent but the result is unknown (timeout, lost connection,
  /// server error). The entry stays `pending_create` and its account is locked
  /// (plan 6.4 rule 3).
  Future<void> markUnknown(String localId, String code) => _update(
    localId,
    (_) => EntriesTableCompanion(
      attempt: Value(SendAttempt.unknown.dbName),
      lastError: Value(code),
    ),
  );

  /// The server has the entry. Keeps its id and the version we saw (plan 7).
  Future<void> markSynced(String localId, ApiTransaction server) => _update(
    localId,
    (_) => EntriesTableCompanion(
      syncState: Value(SyncState.synced.dbName),
      attempt: Value(SendAttempt.none.dbName),
      serverId: Value(server.id),
      baseSnapshot: Value(jsonEncode(server.toSnapshot())),
      unsyncedSince: const Value(null),
      lastError: const Value(null),
    ),
  );

  /// A problem the user has to look at. Nothing is deleted or dropped (plan
  /// 6.4 rule 6). [server] is given when the server did create or already have
  /// the entry, but in a different form.
  Future<void> markNeedsAttention(
    String localId,
    String code, {
    ApiTransaction? server,
  }) => _update(
    localId,
    (_) => EntriesTableCompanion(
      syncState: Value(SyncState.needsAttention.dbName),
      attempt: Value(SendAttempt.none.dbName),
      lastError: Value(code),
      serverId: server == null ? const Value.absent() : Value(server.id),
      baseSnapshot: server == null
          ? const Value.absent()
          : Value(jsonEncode(server.toSnapshot())),
    ),
  );

  Future<void> _update(
    String localId,
    EntriesTableCompanion Function(EntryRow current) changes,
  ) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final row = await (db.select(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).getSingleOrNull();
      if (row == null) return;
      await (db.update(db.entriesTable)
            ..where((t) => t.localId.equals(localId)))
          .write(changes(row).copyWith(updatedAt: Value(_clock())));
    });
    notifyListeners();
  }

  Entry _toEntry(EntryRow r) => Entry(
    localId: r.localId,
    serverId: r.serverId,
    type: EntryType.fromDb(r.type),
    accountId: r.accountId,
    amountCents: r.amountCents,
    currency: r.currency,
    date: r.date,
    categoryId: r.categoryId,
    name: r.name,
    syncState: SyncState.fromDb(r.syncState),
    attempt: SendAttempt.fromDb(r.attempt),
    attemptedAccountId: r.attemptedAccountId,
    baseSnapshot: r.baseSnapshot,
    unsyncedSince: r.unsyncedSince,
    attemptCount: r.attemptCount,
    lastError: r.lastError,
    createdAt: r.createdAt,
  );
}
