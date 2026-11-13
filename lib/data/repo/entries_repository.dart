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

  /// Entries waiting to be created on the server, oldest first: the order they
  /// are sent in (plan 6.2 step 4).
  Future<List<Entry>> loadPendingCreate() async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.entriesTable)
              ..where((t) => t.syncState.equals(SyncState.pendingCreate.dbName))
              ..orderBy([
                (t) => OrderingTerm.asc(t.createdAt),
                (t) => OrderingTerm.asc(t.localId),
              ]))
            .get();
    return rows.map(_toEntry).toList();
  }

  Future<int> countPendingCreate() async {
    final db = await _holder.get();
    final count = db.entriesTable.localId.count();
    final row =
        await (db.selectOnly(db.entriesTable)
              ..addColumns([count])
              ..where(
                db.entriesTable.syncState.equals(
                  SyncState.pendingCreate.dbName,
                ),
              ))
            .getSingle();
    return row.read(count) ?? 0;
  }

  /// The effect of entries that are only on this phone, per account, in minor
  /// units with the sign (expense negative). Entries that the server already
  /// has (a `server_id` is known) are left out: its balance includes them.
  /// Shown next to the server balance, never added to it (decision Q18).
  Future<Map<String, int>> waitingCentsByAccount() async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.entriesTable)..where(
              (t) =>
                  t.syncState.equals(SyncState.synced.dbName).not() &
                  t.serverId.isNull(),
            ))
            .get();
    final sums = <String, int>{};
    for (final r in rows) {
      final signed = EntryType.fromDb(r.type).isCredit
          ? r.amountCents
          : -r.amountCents;
      sums[r.accountId] = (sums[r.accountId] ?? 0) + signed;
    }
    return sums;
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
    (_) => EntriesTableCompanion(
      attempt: Value(SendAttempt.inFlight.dbName),
      attemptedAccountId: Value(accountId),
      lastAttemptAt: Value(_clock()),
    ),
  );

  /// The app was stopped while requests were on their way (or a send ended
  /// without a result being written). Nobody knows what the server did, so
  /// these entries become "unclear" and keep their locked account (plan 6.4).
  /// Only called at the start of a queue run, when no send is running.
  Future<int> resolveStaleInFlight() async {
    final db = await _holder.get();
    final changed =
        await (db.update(
          db.entriesTable,
        )..where((t) => t.attempt.equals(SendAttempt.inFlight.dbName))).write(
          EntriesTableCompanion(
            attempt: Value(SendAttempt.unknown.dbName),
            updatedAt: Value(_clock()),
          ),
        );
    if (changed > 0) notifyListeners();
    return changed;
  }

  /// This request created nothing on the server: it was clearly refused (not
  /// logged in, no permission, busy). The entry stays `pending_create`.
  ///
  /// [attempt] is what the entry was before this request: an earlier unclear
  /// send is still unclear (that request may have arrived), so the account
  /// stays locked (plan 6.4 rule 3).
  Future<void> markNotSent(
    String localId,
    String code, {
    SendAttempt attempt = SendAttempt.none,
  }) => _update(
    localId,
    (_) => EntriesTableCompanion(
      attempt: Value(attempt.dbName),
      lastError: Value(code),
    ),
  );

  /// No request was made at all (for example offline). Only the reason is
  /// written; the unclear state of an earlier send is left alone. One database
  /// write for all [localIds]; entries that already show this reason are not
  /// touched, and nobody is told when nothing changed (this runs at every
  /// retry).
  Future<void> recordNotSent(Iterable<String> localIds, String code) async {
    final ids = localIds.toList();
    if (ids.isEmpty) return;
    final db = await _holder.get();
    final changed =
        await (db.update(db.entriesTable)..where(
              (t) =>
                  t.localId.isIn(ids) &
                  (t.lastError.isNull() | t.lastError.equals(code).not()),
            ))
            .write(
              EntriesTableCompanion(
                lastError: Value(code),
                updatedAt: Value(_clock()),
              ),
            );
    if (changed > 0) notifyListeners();
  }

  /// A request was sent but the result is unknown (timeout, lost connection,
  /// server error). The entry stays `pending_create` and its account is locked
  /// (plan 6.4 rule 3).
  ///
  /// [serverErrors] is the new count of server errors in a row (see
  /// [Entry.attemptCount]); left as it is when null.
  Future<void> markUnknown(String localId, String code, {int? serverErrors}) =>
      _update(
        localId,
        (_) => EntriesTableCompanion(
          attempt: Value(SendAttempt.unknown.dbName),
          lastError: Value(code),
          attemptCount: serverErrors == null
              ? const Value.absent()
              : Value(serverErrors),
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
      attemptCount: const Value(0),
      lastError: const Value(null),
    ),
  );

  /// A problem the user has to look at. Nothing is deleted or dropped (plan
  /// 6.4 rule 6). [server] is given when the server did create or already have
  /// the entry, but in a different form.
  ///
  /// By default the entry counts as "nothing unclear" afterwards (the server
  /// answered). An earlier unclear send must stay unclear, so its account stays
  /// locked (plan 6.4 rule 3): pass [attempt] (what the entry was before the
  /// request that was just refused), or [keepAttempt] to leave it as it is.
  Future<void> markNeedsAttention(
    String localId,
    String code, {
    ApiTransaction? server,
    SendAttempt attempt = SendAttempt.none,
    bool keepAttempt = false,
  }) => _update(
    localId,
    (_) => EntriesTableCompanion(
      syncState: Value(SyncState.needsAttention.dbName),
      attempt: keepAttempt ? const Value.absent() : Value(attempt.dbName),
      lastError: Value(code),
      serverId: server == null ? const Value.absent() : Value(server.id),
      baseSnapshot: server == null
          ? const Value.absent()
          : Value(jsonEncode(server.toSnapshot())),
    ),
  );

  /// The user asks to try an entry again that stopped with a problem. It goes
  /// back to `pending_create`; an unclear earlier send stays unclear (the
  /// locked account and the external id are kept), so trying again can never
  /// create a duplicate. Returns false when the entry is not such an entry.
  Future<bool> retryProblem(String localId) async {
    final db = await _holder.get();
    var changed = false;
    await db.transaction(() async {
      final row = await (db.select(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).getSingleOrNull();
      if (row == null ||
          row.syncState != SyncState.needsAttention.dbName ||
          row.serverId != null) {
        return;
      }
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          syncState: Value(SyncState.pendingCreate.dbName),
          attemptCount: const Value(0),
          lastError: const Value(null),
          updatedAt: Value(_clock()),
        ),
      );
      changed = true;
    });
    if (changed) notifyListeners();
    return changed;
  }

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
    lastAttemptAt: r.lastAttemptAt,
    lastError: r.lastError,
    createdAt: r.createdAt,
  );
}
