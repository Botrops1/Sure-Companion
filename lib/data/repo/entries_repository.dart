import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../api/api_transaction.dart';
import '../../domain/date_period.dart';
import '../../domain/entry.dart';
import '../../domain/server_version.dart';
import '../../domain/split_lines.dart';
import '../../domain/transfer.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';
import 'usage_writes.dart';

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

  /// Key in the `settings` table: the first day of the oldest month the phone
  /// keeps in its history (issue #70).
  static const String historyKeptFromKey = 'history_kept_from';

  /// Saves a new entry on the phone as `pending_create`, together with "this
  /// was the last used account", in one transaction. Returns only after the
  /// data is in the database: the screen may say "Saved" afterwards, not
  /// before (CLAUDE.md, plan 6.4 rule 1).
  ///
  /// With [removeDraftId] the draft the entry was made from is deleted in the
  /// same transaction (decision Q25): there is never both, or neither.
  Future<Entry> createLocal(EntryDraft draft, {String? removeDraftId}) async {
    final db = await _holder.get();
    final now = _clock();
    final localId = _uuid.v4();
    await db.transaction(() async {
      await _removeDraft(db, removeDraftId);
      await _insertNew(db, draft, localId, now);
    });
    notifyListeners();
    return (await byId(localId))!;
  }

  /// Saves one entry split between accounts (issue #58): [drafts] are separate,
  /// ordinary entries (own id, own `external_id`, own account and amount), written
  /// in one database transaction, so there are never some of them without the
  /// others. They are not linked afterwards: each is sent, changed and deleted
  /// on its own, like any entry. The first draft carries the note for the
  /// suggestions and the account the form opens with next time.
  Future<List<Entry>> createSplitLocal(
    List<EntryDraft> drafts, {
    String? removeDraftId,
  }) async {
    assert(drafts.length >= 2);
    final db = await _holder.get();
    final now = _clock();
    final ids = [for (final _ in drafts) _uuid.v4()];
    await db.transaction(() async {
      await _removeDraft(db, removeDraftId);
      for (var i = 0; i < drafts.length; i++) {
        await _insertNew(db, drafts[i], ids[i], now);
      }
      // `_insertNew` remembers the account of each entry; the form should open
      // with the first one next time.
      await db
          .into(db.settingsTable)
          .insertOnConflictUpdate(
            SettingsTableCompanion(
              key: const Value(lastUsedAccountKey),
              value: Value(drafts.first.accountId),
            ),
          );
    });
    notifyListeners();
    return [for (final id in ids) (await byId(id))!];
  }

  /// One new entry: the row, the "most used" count (plan 5.4), the note for the
  /// suggestions and the account used last. Always inside a transaction.
  Future<void> _insertNew(
    AppDatabase db,
    EntryDraft draft,
    String localId,
    DateTime now,
  ) async {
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
            merchantId: Value(draft.merchantId),
            newMerchantName: Value(draft.newMerchantName),
            tagIds: Value(jsonEncode(draft.tagIds)),
            name: draft.name,
            origin: 'phone',
            syncState: SyncState.pendingCreate.dbName,
            unsyncedSince: Value(now),
            splitLines: Value(_encodeSplits(draft.splits)),
            createdAt: now,
            updatedAt: now,
          ),
        );
    // The "most used" order and the note suggestions (plan 5.4) are counted
    // in the same transaction, so a saved entry is always counted once. Every
    // category of a split counts once.
    for (final id in _categoriesOf(draft)) {
      await bumpCategoryUsage(db, id);
    }
    final note = draft.typedNote;
    if (note != null) await rememberNote(db, note, now);
    await db
        .into(db.settingsTable)
        .insertOnConflictUpdate(
          SettingsTableCompanion(
            key: const Value(lastUsedAccountKey),
            value: Value(draft.accountId),
          ),
        );
  }

  static Future<void> _removeDraft(AppDatabase db, String? draftId) async {
    if (draftId == null) return;
    await (db.delete(db.draftsTable)..where((t) => t.id.equals(draftId))).go();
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

  /// Everything that still has to go to the server (a create, a change or a
  /// delete), oldest first: the order they are sent in (plan 6.2 step 4).
  ///
  /// The two halves of a transfer are saved in the same second, so the order
  /// among entries of the same second is fixed here: the half the money leaves
  /// first (plan 6.2 step 4: "the out-half first").
  Future<List<Entry>> loadPending() async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.entriesTable)
              ..where(
                (t) => t.syncState.isIn([
                  SyncState.pendingCreate.dbName,
                  SyncState.pendingUpdate.dbName,
                  SyncState.pendingDelete.dbName,
                ]),
              )
              ..orderBy([
                (t) => OrderingTerm.asc(t.createdAt),
                // false (0) before true (1): the out half before the in half.
                (t) => OrderingTerm.asc(
                  t.type.equals(EntryType.transferIn.dbName),
                ),
                (t) => OrderingTerm.asc(t.localId),
              ]))
            .get();
    return rows.map(_toEntry).toList();
  }

  Future<int> countPending() async {
    final db = await _holder.get();
    final count = db.entriesTable.localId.count();
    final row =
        await (db.selectOnly(db.entriesTable)
              ..addColumns([count])
              ..where(
                db.entriesTable.syncState.isIn([
                  SyncState.pendingCreate.dbName,
                  SyncState.pendingUpdate.dbName,
                  SyncState.pendingDelete.dbName,
                ]),
              ))
            .getSingle();
    return row.read(count) ?? 0;
  }

  /// What the history screen shows (plan 13, screen 7): the entries of
  /// [period], newest first, and every entry the server does not have in its
  /// final form, whatever its date (so nothing that waits is ever hidden).
  /// Entries that are about to be deleted, or whose delete ran into trouble, are
  /// left out: they are gone for the user.
  Future<List<Entry>> loadHistory(DatePeriod period) async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.entriesTable)
              ..where(
                (t) =>
                    t.syncState.equals(SyncState.pendingDelete.dbName).not() &
                    // Deleted by the user, but the delete ran into trouble: the
                    // entry is gone for the user (the waiting screen has it).
                    (t.syncState.equals(SyncState.needsAttention.dbName).not() |
                        t.lastError.isNull() |
                        t.lastError.isIn([
                          EntryError.serverErrorDelete,
                          EntryError.deleteRejected,
                        ]).not()) &
                    ((t.date.isBiggerOrEqualValue(period.start) &
                            t.date.isSmallerOrEqualValue(period.end)) |
                        t.syncState.equals(SyncState.synced.dbName).not()),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.date),
                (t) => OrderingTerm.desc(t.createdAt),
                (t) => OrderingTerm.asc(t.localId),
              ]))
            .get();
    return rows.map(_toEntry).toList();
  }

  /// The newest entries dated up to [today], whatever month they are in, for
  /// the home screen's recent entries (issue #88). Newest first, at most
  /// [limit]; the same entries are left out as in [loadHistory].
  Future<List<Entry>> loadRecent(String today, {int limit = 200}) async {
    final db = await _holder.get();
    final rows =
        await (db.select(db.entriesTable)
              ..where(
                (t) =>
                    t.syncState.equals(SyncState.pendingDelete.dbName).not() &
                    (t.syncState.equals(SyncState.needsAttention.dbName).not() |
                        t.lastError.isNull() |
                        t.lastError.isIn([
                          EntryError.serverErrorDelete,
                          EntryError.deleteRejected,
                        ]).not()) &
                    // A planned entry later this month is not "recent".
                    t.date.isSmallerOrEqualValue(today),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.date),
                (t) => OrderingTerm.desc(t.createdAt),
                (t) => OrderingTerm.asc(t.localId),
              ])
              ..limit(limit))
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
    (row) => EntriesTableCompanion(
      syncState: Value(_heldState(row).dbName),
      attempt: Value(SendAttempt.none.dbName),
      serverId: Value(server.id),
      baseSnapshot: Value(jsonEncode(server.toSnapshot())),
      kind: Value(server.kind),
      excluded: Value(server.excluded),
      unsyncedSince: _splitWaits(row)
          ? Value(row.unsyncedSince ?? _clock())
          : const Value(null),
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
  /// back to waiting for what it was waiting for (a create if the server does
  /// not have it; else a change, or a delete after "stopped while deleting");
  /// an unclear earlier send stays unclear (the locked account and the external
  /// id are kept), so trying again can never create a duplicate. Returns false
  /// when the entry is not such an entry.
  Future<bool> retryProblem(String localId) async {
    final db = await _holder.get();
    var changed = false;
    await db.transaction(() async {
      final row = await _row(db, localId);
      if (row == null ||
          row.syncState != SyncState.needsAttention.dbName ||
          EntryError.needsResolving(row.lastError)) {
        return;
      }
      final SyncState next;
      if (EntryError.isDeleteStop(row.lastError)) {
        // The user wanted it gone: try the delete again, never a create or a
        // change.
        next = SyncState.pendingDelete;
      } else if (row.serverId == null) {
        next = SyncState.pendingCreate;
      } else {
        next = SyncState.pendingUpdate;
      }
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          syncState: Value(next.dbName),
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

  // ---- Edit and delete (plan 6.5) ------------------------------------------

  /// Saves what the user changed in an entry, on the phone first (plan 6.4 rule
  /// 1). The row decides what happens next (plan 6.5):
  ///
  /// - waiting to be created: stays `pending_create` (the account stays locked
  ///   while a send is unclear, which `EntryUploader` takes care of),
  /// - on the server: becomes `pending_update`; an entry that is edited again
  ///   before it went up stays ONE pending update,
  /// - a problem: goes back to waiting (create if the server does not have it,
  ///   else update), because the user just fixed it.
  ///
  /// Splits, web transfers and entries about to be deleted cannot be edited.
  Future<EditOutcome> updateLocal(String localId, EntryDraft draft) async {
    final db = await _holder.get();
    var outcome = EditOutcome.saved;
    var changed = false;
    await db.transaction(() async {
      final row = await _row(db, localId);
      if (row == null) {
        outcome = EditOutcome.notFound;
        return;
      }
      final entry = _toEntry(row);
      if (!entry.canEdit) {
        outcome = EditOutcome.notEditable;
        return;
      }
      // Sure ignores a blank merchant on a change (plan 1), so a merchant that
      // the server has cannot be removed: it is kept.
      final keepsMerchant =
          draft.merchantId == null &&
          draft.newMerchantName == null &&
          row.serverId != null &&
          row.merchantId != null;
      final merchantId = keepsMerchant ? row.merchantId : draft.merchantId;
      final newMerchantName = keepsMerchant ? null : draft.newMerchantName;
      final same =
          row.type == draft.type.dbName &&
          row.accountId == draft.accountId &&
          row.amountCents == draft.amountCents &&
          row.currency == draft.currency &&
          row.date == draft.date &&
          row.categoryId == draft.categoryId &&
          row.merchantId == merchantId &&
          row.newMerchantName == newMerchantName &&
          Entry.sameTags(entry.tagIds, draft.tagIds) &&
          row.name == draft.name &&
          _sameSplits(entry.splitLines, draft.splits);
      if (same && entry.syncState != SyncState.needsAttention) return;

      final now = _clock();
      final next = _stateAfterEdit(row);
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          type: Value(draft.type.dbName),
          accountId: Value(draft.accountId),
          amountCents: Value(draft.amountCents),
          currency: Value(draft.currency),
          date: Value(draft.date),
          categoryId: Value(draft.categoryId),
          merchantId: Value(merchantId),
          newMerchantName: Value(newMerchantName),
          tagIds: Value(jsonEncode(draft.tagIds)),
          name: Value(draft.name),
          // A split that is not on the server yet follows the form. (A split
          // the server holds makes the entry read-only, so it never gets here.)
          splitLines: Value(_encodeSplits(draft.splits)),
          splitSent: const Value(false),
          syncState: Value(next.dbName),
          lastError: const Value(null),
          attemptCount: const Value(0),
          // "Unsynced for ..." counts from the first change that the server
          // does not have.
          unsyncedSince: Value(row.unsyncedSince ?? now),
          updatedAt: Value(now),
        ),
      );
      final before = {
        if (entry.splitLines != null)
          for (final l in entry.splitLines!) l.categoryId
        else if (row.categoryId != null)
          row.categoryId!,
      };
      for (final id in _categoriesOf(draft)) {
        if (!before.contains(id)) await bumpCategoryUsage(db, id);
      }
      final note = draft.typedNote;
      if (note != null && note.trim() != row.name) {
        await rememberNote(db, note, now);
      }
      changed = true;
    });
    if (changed) notifyListeners();
    return outcome;
  }

  /// The user deletes an entry (the screen has already asked "sure?").
  ///
  /// - never reached the server (`attempt = none`): removed from the phone,
  ///   nothing is sent (plan 6.4 rule 5),
  /// - a send is unclear: becomes `pending_delete` WITHOUT a server id; the
  ///   sync first sends the create again, which returns the entry if it
  ///   arrived, and then deletes it by its id (rule 4),
  /// - on the server: becomes `pending_delete` (edits that were waiting are
  ///   dropped, plan 6.5).
  Future<DeleteOutcome> requestDelete(String localId) async {
    final db = await _holder.get();
    var outcome = DeleteOutcome.notAllowed;
    await db.transaction(() async {
      final row = await _row(db, localId);
      if (row == null) return;
      outcome = await _deleteRow(db, row);
    });
    if (outcome != DeleteOutcome.notAllowed) notifyListeners();
    return outcome;
  }

  /// [requestDelete] for one row, inside the caller's transaction.
  Future<DeleteOutcome> _deleteRow(AppDatabase db, EntryRow row) async {
    final entry = _toEntry(row);
    if (entry.isReadOnly) return DeleteOutcome.notAllowed;
    if (entry.syncState == SyncState.pendingDelete) {
      return DeleteOutcome.queued;
    }
    if (row.serverId == null && row.attempt == SendAttempt.none.dbName) {
      await (db.delete(
        db.entriesTable,
      )..where((t) => t.localId.equals(row.localId))).go();
      return DeleteOutcome.removedLocally;
    }
    final now = _clock();
    await (db.update(
      db.entriesTable,
    )..where((t) => t.localId.equals(row.localId))).write(
      EntriesTableCompanion(
        syncState: Value(SyncState.pendingDelete.dbName),
        lastError: const Value(null),
        attemptCount: const Value(0),
        unsyncedSince: Value(row.unsyncedSince ?? now),
        updatedAt: Value(now),
      ),
    );
    return DeleteOutcome.queued;
  }

  SyncState _stateAfterEdit(EntryRow row) => switch (SyncState.fromDb(
    row.syncState,
  )) {
    SyncState.synced || SyncState.pendingUpdate => SyncState.pendingUpdate,
    SyncState.pendingCreate => SyncState.pendingCreate,
    SyncState.pendingDelete => SyncState.pendingDelete, // unreachable
    SyncState.needsAttention =>
      row.serverId == null ? SyncState.pendingCreate : SyncState.pendingUpdate,
  };

  // ---- Transfers (M7, plan 6.5 last row) -----------------------------------

  /// Saves a transfer on the phone: its two halves, in ONE transaction, both
  /// waiting to be created (plan 6.4 rule 1: the screen says "Saved" only after
  /// this returns). Each half is an entry of its own with its own `external_id`
  /// (its local id), so every send rule of 6.4 holds for each half separately.
  ///
  /// With [removeDraftId] the draft it was made from is deleted in the same
  /// transaction (decision Q25).
  Future<Transfer> createTransferLocal(
    TransferDraft draft, {
    String? removeDraftId,
  }) async {
    final db = await _holder.get();
    final now = _clock();
    final groupId = _uuid.v4();
    await db.transaction(() async {
      await _removeDraft(db, removeDraftId);
      for (final out in [true, false]) {
        await db
            .into(db.entriesTable)
            .insert(
              EntriesTableCompanion.insert(
                localId: _uuid.v4(),
                type:
                    (out ? EntryType.transferOut : EntryType.transferIn).dbName,
                transferGroupId: Value(groupId),
                accountId: out ? draft.fromAccountId : draft.toAccountId,
                amountCents: draft.amountCents,
                currency: draft.currency,
                date: draft.date,
                name: out ? draft.outName : draft.inName,
                origin: 'phone',
                syncState: SyncState.pendingCreate.dbName,
                unsyncedSince: Value(now),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
      final note = draft.typedNote;
      if (note != null) await rememberNote(db, note, now);
      await db
          .into(db.settingsTable)
          .insertOnConflictUpdate(
            SettingsTableCompanion(
              key: const Value(lastUsedAccountKey),
              value: Value(draft.fromAccountId),
            ),
          );
    });
    notifyListeners();
    return (await loadTransfer(groupId))!;
  }

  /// The halves of a transfer that are on the phone, or null if there are none.
  Future<Transfer?> loadTransfer(String groupId) async {
    final db = await _holder.get();
    final rows = await (db.select(
      db.entriesTable,
    )..where((t) => t.transferGroupId.equals(groupId))).get();
    if (rows.isEmpty) return null;
    return transferOf(groupId, rows.map(_toEntry));
  }

  /// Every half the phone has of the transfers in [groupIds], by group id.
  Future<Map<String, List<Entry>>> loadTransferHalves(
    Set<String> groupIds,
  ) async {
    if (groupIds.isEmpty) return const {};
    final db = await _holder.get();
    final rows = await (db.select(
      db.entriesTable,
    )..where((t) => t.transferGroupId.isIn(groupIds))).get();
    final halves = <String, List<Entry>>{};
    for (final row in rows) {
      halves.putIfAbsent(row.transferGroupId!, () => []).add(_toEntry(row));
    }
    return halves;
  }

  /// Changes both halves together, on the phone first (plan 6.5: "edit both
  /// halves together"). A half that changed follows the normal rules of an edit
  /// (a waiting create stays one create; a synced half becomes a waiting
  /// change; a problem goes back to waiting). The sync sends the change of a
  /// synced half as "delete the old half, create a new one" (see
  /// `EntryChangeUploader`). A half that did not change is left alone.
  ///
  /// A transfer with only one half on the phone cannot be edited.
  Future<EditOutcome> updateTransferLocal(
    String groupId,
    TransferDraft draft,
  ) async {
    final db = await _holder.get();
    var outcome = EditOutcome.saved;
    var changed = false;
    await db.transaction(() async {
      final rows = await (db.select(
        db.entriesTable,
      )..where((t) => t.transferGroupId.equals(groupId))).get();
      if (rows.isEmpty) {
        outcome = EditOutcome.notFound;
        return;
      }
      final transfer = transferOf(groupId, rows.map(_toEntry));
      if (!transfer.canEdit) {
        outcome = EditOutcome.notEditable;
        return;
      }
      final now = _clock();
      for (final out in [true, false]) {
        final entry = out ? transfer.out! : transfer.into!;
        final accountId = out ? draft.fromAccountId : draft.toAccountId;
        final name = out ? draft.outName : draft.inName;
        final same =
            entry.accountId == accountId &&
            entry.amountCents == draft.amountCents &&
            entry.currency == draft.currency &&
            entry.date == draft.date &&
            entry.name == name;
        if (same && !entry.needsAttention) continue;
        final row = rows.firstWhere((r) => r.localId == entry.localId);
        await (db.update(
          db.entriesTable,
        )..where((t) => t.localId.equals(entry.localId))).write(
          EntriesTableCompanion(
            accountId: Value(accountId),
            amountCents: Value(draft.amountCents),
            currency: Value(draft.currency),
            date: Value(draft.date),
            name: Value(name),
            syncState: Value(_stateAfterEdit(row).dbName),
            lastError: const Value(null),
            attemptCount: const Value(0),
            unsyncedSince: Value(row.unsyncedSince ?? now),
            updatedAt: Value(now),
          ),
        );
        changed = true;
      }
      final note = draft.typedNote;
      if (changed && note != null && note.trim() != transfer.first.name) {
        await rememberNote(db, note, now);
      }
    });
    if (changed) notifyListeners();
    return outcome;
  }

  /// Deletes the whole transfer (the screen has asked "sure?"): each half
  /// follows the rules of [requestDelete], in one transaction. A transfer that
  /// never reached the server is simply gone; a half the server has is deleted
  /// there as soon as that can be done. Works whether or not Sure has matched
  /// the pair as a transfer in the meantime.
  Future<DeleteOutcome> requestDeleteTransfer(String groupId) async {
    final db = await _holder.get();
    var outcome = DeleteOutcome.notAllowed;
    await db.transaction(() async {
      final rows = await (db.select(
        db.entriesTable,
      )..where((t) => t.transferGroupId.equals(groupId))).get();
      var queued = false;
      var removed = false;
      for (final row in rows) {
        switch (await _deleteRow(db, row)) {
          case DeleteOutcome.queued:
            queued = true;
          case DeleteOutcome.removedLocally:
            removed = true;
          case DeleteOutcome.notAllowed:
            break;
        }
      }
      outcome = queued
          ? DeleteOutcome.queued
          : removed
          ? DeleteOutcome.removedLocally
          : DeleteOutcome.notAllowed;
    });
    if (outcome != DeleteOutcome.notAllowed) notifyListeners();
    return outcome;
  }

  /// The other half of the transfer [entry] belongs to, or null.
  Future<Entry?> partnerOf(Entry entry) async {
    final group = entry.transferGroupId;
    if (group == null) return null;
    final transfer = await loadTransfer(group);
    if (transfer == null) return null;
    return transfer.halves.where((h) => h.localId != entry.localId).firstOrNull;
  }

  // ---- The user's answer on the resolve screen (plan 7, 13 screen 9) -------

  /// "Keep server version": the phone takes over what the server has (the
  /// version saved when the problem was found) and the entry is `synced` again.
  /// Returns false if the entry has no server version to take.
  Future<bool> keepServerVersion(String localId) async {
    final db = await _holder.get();
    var done = false;
    await db.transaction(() async {
      final row = await _row(db, localId);
      final version = ServerVersion.fromJsonText(row?.baseSnapshot);
      if (row == null ||
          version == null ||
          row.serverId == null ||
          row.syncState == SyncState.synced.dbName) {
        return;
      }
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          type: Value(_typeForServer(row, version.income)),
          accountId: Value(version.accountId),
          amountCents: Value(version.amountCents),
          currency: Value(version.currency),
          date: Value(version.date),
          categoryId: Value(version.categoryId),
          merchantId: Value(version.merchantId),
          newMerchantName: const Value(null),
          tagIds: Value(jsonEncode(version.tagIds)),
          name: Value(version.name),
          // The user chose the server's version: a split the phone had not
          // sent is given up with the rest of the phone's change.
          splitLines: const Value(null),
          splitSent: const Value(false),
          syncState: Value(SyncState.synced.dbName),
          attempt: Value(SendAttempt.none.dbName),
          attemptedAccountId: const Value(null),
          attemptCount: const Value(0),
          lastError: const Value(null),
          unsyncedSince: const Value(null),
          updatedAt: Value(_clock()),
        ),
      );
      done = true;
    });
    if (done) notifyListeners();
    return done;
  }

  /// "Keep phone version": the phone's version goes up as a normal change. The
  /// stored server version is the one the problem was found with, so the next
  /// check compares with that.
  Future<bool> keepPhoneVersion(String localId) async {
    final db = await _holder.get();
    var done = false;
    await db.transaction(() async {
      final row = await _row(db, localId);
      if (row == null ||
          row.serverId == null ||
          row.syncState != SyncState.needsAttention.dbName) {
        return;
      }
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          syncState: Value(SyncState.pendingUpdate.dbName),
          attempt: Value(SendAttempt.none.dbName),
          attemptedAccountId: const Value(null),
          attemptCount: const Value(0),
          lastError: const Value(null),
          updatedAt: Value(_clock()),
        ),
      );
      done = true;
    });
    if (done) notifyListeners();
    return done;
  }

  /// "Re-create it": the server no longer has the entry (it was deleted in the
  /// web app), so it is created again as a new transaction with a fresh
  /// `external_id` (the old one belonged to the deleted transaction).
  Future<bool> recreate(String localId) async {
    final db = await _holder.get();
    var done = false;
    await db.transaction(() async {
      final row = await _row(db, localId);
      if (row == null ||
          row.serverId == null ||
          row.syncState != SyncState.needsAttention.dbName) {
        return;
      }
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          syncState: Value(SyncState.pendingCreate.dbName),
          serverId: const Value(null),
          externalId: Value(_uuid.v4()),
          baseSnapshot: const Value(null),
          attempt: Value(SendAttempt.none.dbName),
          attemptedAccountId: const Value(null),
          attemptCount: const Value(0),
          lastError: const Value(null),
          updatedAt: Value(_clock()),
        ),
      );
      done = true;
    });
    if (done) notifyListeners();
    return done;
  }

  /// "Discard": the user gives up the phone's change of an entry that the
  /// server no longer has. The entry leaves the phone; nothing is sent. Only
  /// for an entry in trouble that the server had.
  Future<bool> discard(String localId) async {
    final db = await _holder.get();
    var done = false;
    await db.transaction(() async {
      final row = await _row(db, localId);
      if (row == null ||
          row.serverId == null ||
          row.syncState != SyncState.needsAttention.dbName) {
        return;
      }
      await (db.delete(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).go();
      done = true;
    });
    if (done) notifyListeners();
    return done;
  }

  // ---- Merchants and tags that went missing (plan 6.2 step 3) -------------------

  /// The sync made the merchant the user typed (or found it on the server by
  /// name): the entry now points at it and no longer carries the typed name. Does
  /// nothing if the user changed the merchant of the entry in the meantime.
  Future<void> merchantCreated(
    String localId,
    String typedName,
    String merchantId,
  ) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final row = await _row(db, localId);
      if (row == null || row.newMerchantName != typedName) return;
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          merchantId: Value(merchantId),
          newMerchantName: const Value(null),
          updatedAt: Value(_clock()),
        ),
      );
    });
    notifyListeners();
  }

  /// The user's answer to "a tag of this entry is gone": the missing tags leave
  /// the entry ([goneIds]) and it waits again. Returns false if the entry is not
  /// in trouble for a tag.
  Future<bool> removeTags(String localId, Set<String> goneIds) async {
    final db = await _holder.get();
    var done = false;
    await db.transaction(() async {
      final row = await _row(db, localId);
      if (row == null || row.syncState != SyncState.needsAttention.dbName) {
        return;
      }
      final kept = [
        for (final t in _decodeTags(row.tagIds))
          if (!goneIds.contains(t)) t,
      ];
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          tagIds: Value(jsonEncode(kept)),
          syncState: Value(
            (row.serverId == null
                    ? SyncState.pendingCreate
                    : SyncState.pendingUpdate)
                .dbName,
          ),
          attemptCount: const Value(0),
          lastError: const Value(null),
          updatedAt: Value(_clock()),
        ),
      );
      done = true;
    });
    if (done) notifyListeners();
    return done;
  }

  /// The user's answer to "the merchant of this entry is gone": another merchant
  /// ([merchantId]), or none (null; not for an entry that the server has, which
  /// cannot lose its merchant through the API, plan 1). The entry waits again.
  Future<bool> replaceMerchant(String localId, String? merchantId) async {
    final db = await _holder.get();
    var done = false;
    await db.transaction(() async {
      final row = await _row(db, localId);
      if (row == null ||
          row.syncState != SyncState.needsAttention.dbName ||
          (merchantId == null && row.serverId != null)) {
        return;
      }
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          merchantId: Value(merchantId),
          newMerchantName: const Value(null),
          syncState: Value(
            (row.serverId == null
                    ? SyncState.pendingCreate
                    : SyncState.pendingUpdate)
                .dbName,
          ),
          attemptCount: const Value(0),
          lastError: const Value(null),
          updatedAt: Value(_clock()),
        ),
      );
      done = true;
    });
    if (done) notifyListeners();
    return done;
  }

  // ---- What the sync writes ------------------------------------------------

  /// The server answered a create (or the re-send before a delete) with this
  /// transaction. Decides what the row becomes, looking at the row AS IT IS NOW
  /// in one transaction, so an edit or a delete that the user made while the
  /// request was on its way is never lost:
  ///
  /// - delete was asked meanwhile: stays `pending_delete`, now with the id,
  /// - the server holds what the row holds now: `synced`,
  /// - the server holds what was sent, but the user changed the entry since (or
  ///   changed the account while the send was unclear, plan 6.4 rule 3):
  ///   `pending_update`, a normal change goes up next,
  /// - anything else (edited in the web app, another number of decimals):
  ///   `needs_attention`, never "synced".
  ///
  /// [sent] is the entry as it was when the request left, [sentAccountId] the
  /// account that request went to.
  Future<Settled> settleCreated(
    Entry sent,
    String sentAccountId,
    ApiTransaction server,
  ) async {
    final db = await _holder.get();
    var result = Settled.gone;
    await db.transaction(() async {
      final row = await _row(db, sent.localId);
      if (row == null) return;
      final base = jsonEncode(server.toSnapshot());
      final version = ServerVersion.fromMap(server.toSnapshot())!;
      final now = _clock();
      Future<void> write(EntriesTableCompanion c) =>
          (db.update(db.entriesTable)
                ..where((t) => t.localId.equals(sent.localId)))
              .write(c.copyWith(updatedAt: Value(now)));

      final holdsServerId = EntriesTableCompanion(
        serverId: Value(server.id),
        // The server id is known now; the id of the create is no longer needed
        // (and an id next to a server id would look like a move in progress).
        externalId: const Value(null),
        baseSnapshot: Value(base),
        attempt: Value(SendAttempt.none.dbName),
        attemptedAccountId: const Value(null),
        attemptCount: const Value(0),
        lastError: const Value(null),
        kind: Value(server.kind),
        excluded: Value(server.excluded),
      );
      if (row.syncState == SyncState.pendingDelete.dbName) {
        await write(holdsServerId);
        result = Settled.deleting;
        return;
      }
      final current = _toEntry(row);
      if (current.matches(version)) {
        await write(
          holdsServerId.copyWith(
            syncState: Value(_heldState(row).dbName),
            unsyncedSince: _splitWaits(row)
                ? Value(row.unsyncedSince ?? now)
                : const Value(null),
            readOnlyReason: Value(server.readOnlyReason),
          ),
        );
        result = Settled.synced;
        return;
      }
      final serverHoldsWhatWasSent =
          version.amountCents == sent.amountCents &&
          version.income == sent.isCredit &&
          version.date == sent.date &&
          version.currency == sent.currency &&
          version.categoryId == sent.categoryId &&
          version.merchantId == sent.merchantId &&
          Entry.sameTags(version.tagIds, sent.tagIds) &&
          version.name == sent.name &&
          version.accountId == sentAccountId;
      if (serverHoldsWhatWasSent) {
        await write(
          holdsServerId.copyWith(
            syncState: Value(SyncState.pendingUpdate.dbName),
            unsyncedSince: Value(row.unsyncedSince ?? now),
          ),
        );
        result = Settled.changeFollows;
        return;
      }
      await write(
        holdsServerId.copyWith(
          syncState: Value(SyncState.needsAttention.dbName),
          lastError: const Value(EntryError.differsFromServer),
        ),
      );
      result = Settled.differs;
    });
    notifyListeners();
    return result;
  }

  /// The server answered a PATCH with this transaction. Same idea as
  /// [settleCreated]: the row as it is now decides.
  Future<Settled> settleUpdated(Entry sent, ApiTransaction server) async {
    final db = await _holder.get();
    var result = Settled.gone;
    await db.transaction(() async {
      final row = await _row(db, sent.localId);
      if (row == null) return;
      final base = jsonEncode(server.toSnapshot());
      final version = ServerVersion.fromMap(server.toSnapshot())!;
      final now = _clock();
      Future<void> write(EntriesTableCompanion c) =>
          (db.update(db.entriesTable)
                ..where((t) => t.localId.equals(sent.localId)))
              .write(c.copyWith(updatedAt: Value(now)));

      final stored = EntriesTableCompanion(
        serverId: Value(server.id),
        baseSnapshot: Value(base),
        attemptCount: const Value(0),
        lastError: const Value(null),
        kind: Value(server.kind),
        excluded: Value(server.excluded),
      );
      if (row.syncState == SyncState.pendingDelete.dbName) {
        await write(stored);
        result = Settled.deleting;
        return;
      }
      if (_toEntry(row).matches(version)) {
        await write(
          stored.copyWith(
            syncState: Value(_heldState(row).dbName),
            unsyncedSince: _splitWaits(row)
                ? Value(row.unsyncedSince ?? now)
                : const Value(null),
            readOnlyReason: Value(server.readOnlyReason),
          ),
        );
        result = Settled.synced;
        return;
      }
      if (sent.matches(version)) {
        // The user changed it again while this change was on its way.
        await write(
          stored.copyWith(
            syncState: Value(SyncState.pendingUpdate.dbName),
            unsyncedSince: Value(row.unsyncedSince ?? now),
          ),
        );
        result = Settled.changeFollows;
        return;
      }
      await write(
        stored.copyWith(
          syncState: Value(SyncState.needsAttention.dbName),
          lastError: const Value(EntryError.differsFromServer),
        ),
      );
      result = Settled.differs;
    });
    notifyListeners();
    return result;
  }

  /// The server already holds what the phone holds (a change whose answer was
  /// lost, or an edit that undid itself): nothing to send. The entry is
  /// `synced` with this version as the one last seen.
  Future<void> markSyncedWith(String localId, ApiTransaction server) => _update(
    localId,
    (row) => EntriesTableCompanion(
      syncState: Value(_heldState(row).dbName),
      attempt: Value(SendAttempt.none.dbName),
      serverId: Value(server.id),
      baseSnapshot: Value(jsonEncode(server.toSnapshot())),
      readOnlyReason: Value(server.readOnlyReason),
      kind: Value(server.kind),
      excluded: Value(server.excluded),
      unsyncedSince: _splitWaits(row)
          ? Value(row.unsyncedSince ?? _clock())
          : const Value(null),
      attemptCount: const Value(0),
      lastError: const Value(null),
    ),
  );

  /// The server holds the split of [localId] (Sure answered the split request,
  /// or a repeat found the same split already there). [parts] are the parts
  /// Sure made, in the order of the entry's lines (same category and amount);
  /// their ids are kept so the download can leave them out of the history.
  ///
  /// The entry becomes `synced` and read-only (`split`): from here on the phone
  /// only shows it, like a split made in the web app (plan 2 point 1). Any
  /// downloaded copy of a part that slipped in before is removed in the same
  /// transaction.
  Future<void> markSplitSent(String localId, List<ApiTransaction> parts) async {
    final db = await _holder.get();
    var done = false;
    await db.transaction(() async {
      final row = await _row(db, localId);
      final lines = SplitLines.decode(row?.splitLines);
      if (row == null || lines == null) return;
      // Match each line to a part with the same category and amount (the
      // server may list the parts in another order).
      final free = [...parts];
      final linked = <SplitLine>[];
      for (final line in lines) {
        final i = free.indexWhere(
          (p) => p.categoryId == line.categoryId && p.amountCents == line.cents,
        );
        linked.add(line.withServerId(i < 0 ? null : free.removeAt(i).id));
      }
      // The user may have changed the entry while the request was on its way.
      // If the lines changed, this split is not the one the phone wants any
      // more: leave the row alone, the next send reads the split and asks.
      if (!SplitLines.sameParts(lines, linked)) {
        // (same categories and amounts as sent are required)
        return;
      }
      // Anything else that waits (a delete, a change of another field) stays
      // waiting: only an entry that holds exactly the server's version is
      // `synced`.
      final version = ServerVersion.fromJsonText(row.baseSnapshot);
      final stillWaiting =
          row.syncState == SyncState.pendingDelete.dbName ||
          row.syncState == SyncState.needsAttention.dbName ||
          (version != null && !_toEntry(row).matches(version));
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          splitLines: Value(SplitLines.encode(linked)),
          splitSent: const Value(true),
          syncState: stillWaiting
              ? const Value.absent()
              : Value(SyncState.synced.dbName),
          readOnlyReason: const Value(EntryReadOnly.split),
          attempt: Value(SendAttempt.none.dbName),
          unsyncedSince: stillWaiting
              ? const Value.absent()
              : const Value(null),
          attemptCount: const Value(0),
          lastError: const Value(null),
          updatedAt: Value(_clock()),
        ),
      );
      final ids = [for (final p in parts) p.id];
      await (db.delete(
        db.entriesTable,
      )..where((t) => t.origin.equals('server') & t.serverId.isIn(ids))).go();
      done = true;
    });
    if (done) notifyListeners();
  }

  /// A change or a delete found that the server version is not the one the
  /// phone saw (plan 7). [code] is [EntryError.conflict] or
  /// [EntryError.deleteConflict]. The newly read version is stored, so "keep
  /// phone version" compares with it next time and "keep server version" can
  /// show it. Nothing was sent.
  Future<void> markChangedOnServer(
    String localId,
    String code,
    ApiTransaction server,
  ) => _update(
    localId,
    (_) => EntriesTableCompanion(
      syncState: Value(SyncState.needsAttention.dbName),
      baseSnapshot: Value(jsonEncode(server.toSnapshot())),
      attemptCount: const Value(0),
      lastError: Value(code),
    ),
  );

  /// The server answered 404 for an entry the phone wants to change: it was
  /// deleted in the web app (plan 6.3).
  Future<void> markGoneOnServer(String localId) => _update(
    localId,
    (_) => EntriesTableCompanion(
      syncState: Value(SyncState.needsAttention.dbName),
      attemptCount: const Value(0),
      lastError: const Value(EntryError.goneOnServer),
    ),
  );

  /// Writes the time of an attempt that has no unclear state (a change or a
  /// delete: repeating those is safe).
  Future<void> markAttemptStarted(String localId) => _update(
    localId,
    (_) => EntriesTableCompanion(lastAttemptAt: Value(_clock())),
  );

  /// A server error (HTTP 5xx) while changing or deleting. Counted like the
  /// ones of a create (plan 6.3); the entry keeps its state until the count
  /// reaches the limit.
  Future<void> markServerErrorCount(String localId, String code, int count) =>
      _update(
        localId,
        (_) => EntriesTableCompanion(
          attemptCount: Value(count),
          lastError: Value(code),
        ),
      );

  /// The entry is gone from the server, and the user's delete (or the
  /// server's 404) finished it: the row leaves the phone.
  Future<void> removeLocal(String localId) async {
    final db = await _holder.get();
    await (db.delete(
      db.entriesTable,
    )..where((t) => t.localId.equals(localId))).go();
    notifyListeners();
  }

  /// The move of a synced entry to another account is about to start: the fresh
  /// `external_id` is written BEFORE the old transaction is deleted. A row that
  /// has both a server id and an `external_id` is therefore "a move that may
  /// have deleted the old transaction": if the app stops right after the DELETE,
  /// the next check finds the transaction gone and finishes the move instead of
  /// asking "re-create or discard?" (see `EntryChangeUploader`).
  Future<void> beginMove(String localId) => _update(
    localId,
    (row) => row.serverId == null
        ? const EntriesTableCompanion()
        : EntriesTableCompanion(externalId: Value(_uuid.v4())),
  );

  /// The old transaction is deleted on the server because the entry moves to
  /// another account (Sure cannot change the account, plan 1). The row becomes
  /// a new create with a fresh `external_id` in one step (plan 6.4 rule 3).
  Future<void> startMove(String localId) async {
    final db = await _holder.get();
    await db.transaction(() async {
      await (db.update(
        db.entriesTable,
      )..where((t) => t.localId.equals(localId))).write(
        EntriesTableCompanion(
          syncState: Value(SyncState.pendingCreate.dbName),
          serverId: const Value(null),
          externalId: Value(_uuid.v4()),
          baseSnapshot: const Value(null),
          attempt: Value(SendAttempt.none.dbName),
          attemptedAccountId: const Value(null),
          attemptCount: const Value(0),
          lastError: const Value(null),
          updatedAt: Value(_clock()),
        ),
      );
    });
    notifyListeners();
  }

  // ---- Download (plan 6.2 step 5) ------------------------------------------

  /// Merges the transactions of the current period into the phone's copy.
  ///
  /// - A transaction the phone does not know is added (`origin = server`).
  /// - One the phone knows and has not changed is overwritten by the server's
  ///   version. One with changes of its own keeps the phone's version; the
  ///   check before the upload finds out who is right (plan 7).
  /// - One that the phone made but never saw confirmed (matched by its
  ///   `external_id`) is linked to its server id, like a create answer.
  /// - Entries of [accountIds] with a date in [period] that the server did not
  ///   list, that the phone has not changed, are removed, but only when
  ///   [complete] (the whole list was read and understood).
  ///
  /// With [viewOnly] (an older month, issue #19) every entry that is stored or
  /// updated is marked [EntryReadOnly.older]: the phone only shows it.
  Future<MergeReport> mergeServerTransactions(
    List<ApiTransaction> transactions, {
    required Set<String> accountIds,
    required DatePeriod period,
    required bool complete,
    bool viewOnly = false,
  }) async {
    final db = await _holder.get();
    var added = 0;
    var updated = 0;
    var linked = 0;
    var removed = 0;
    await db.transaction(() async {
      final rows = await db.select(db.entriesTable).get();
      final byServerId = {
        for (final r in rows)
          if (r.serverId != null) r.serverId!: r,
      };
      // Entries the phone made whose answer it never saw: found by the id it
      // sent. (An id belongs to this phone only with source sure_companion.)
      final unlinked = {
        for (final r in rows)
          if (r.serverId == null) r.externalId ?? r.localId: r,
      };
      final now = _clock();
      final seen = <String>{};
      // The parts of splits made on the phone: Sure lists them as ordinary
      // transactions, but the history shows the entry they belong to once.
      final splitParts = <String>{
        for (final r in rows)
          if (r.splitSent)
            for (final l
                in SplitLines.decode(r.splitLines) ?? const <SplitLine>[])
              if (l.serverId != null) l.serverId!,
      };
      for (final t in transactions) {
        seen.add(t.id);
        if (splitParts.contains(t.id)) continue;
        final readOnly =
            t.readOnlyReason ?? (viewOnly ? EntryReadOnly.older : null);
        var row = byServerId[t.id];
        if (row == null &&
            t.externalId != null &&
            t.source == ApiTransaction.sourceName) {
          row = unlinked[t.externalId];
          if (row != null) {
            await _linkToServer(db, row, t, now);
            linked++;
            continue;
          }
        }
        if (row == null) {
          await db
              .into(db.entriesTable)
              .insert(
                EntriesTableCompanion.insert(
                  localId: _uuid.v4(),
                  serverId: Value(t.id),
                  type: t.income ? 'income' : 'expense',
                  accountId: t.accountId,
                  amountCents: t.amountCents,
                  currency: t.currency,
                  date: t.date,
                  categoryId: Value(t.categoryId),
                  merchantId: Value(t.merchantId),
                  tagIds: Value(jsonEncode(t.tagIds)),
                  name: t.name,
                  origin: 'server',
                  syncState: SyncState.synced.dbName,
                  baseSnapshot: Value(jsonEncode(t.toSnapshot())),
                  readOnlyReason: Value(readOnly),
                  kind: Value(t.kind),
                  excluded: Value(t.excluded),
                  createdAt: now,
                  updatedAt: now,
                ),
              );
          added++;
          continue;
        }
        if (row.syncState != SyncState.synced.dbName) continue;
        final snapshot = jsonEncode(t.toSnapshot());
        if (_sameAsRow(row, t) &&
            row.baseSnapshot == snapshot &&
            row.readOnlyReason == readOnly &&
            row.kind == t.kind &&
            row.excluded == t.excluded) {
          continue;
        }
        await (db.update(
          db.entriesTable,
        )..where((r) => r.localId.equals(row!.localId))).write(
          EntriesTableCompanion(
            type: Value(_typeForServer(row, t.income)),
            accountId: Value(t.accountId),
            amountCents: Value(t.amountCents),
            currency: Value(t.currency),
            date: Value(t.date),
            categoryId: Value(t.categoryId),
            merchantId: Value(t.merchantId),
            tagIds: Value(jsonEncode(t.tagIds)),
            name: Value(t.name),
            baseSnapshot: Value(snapshot),
            readOnlyReason: Value(readOnly),
            kind: Value(t.kind),
            excluded: Value(t.excluded),
            updatedAt: Value(now),
          ),
        );
        updated++;
      }
      if (complete) {
        for (final row in rows) {
          if (row.syncState == SyncState.synced.dbName &&
              row.serverId != null &&
              !seen.contains(row.serverId) &&
              accountIds.contains(row.accountId) &&
              period.contains(row.date)) {
            await (db.delete(
              db.entriesTable,
            )..where((r) => r.localId.equals(row.localId))).go();
            removed++;
          }
        }
      }
    });
    if (added + updated + linked + removed > 0) notifyListeners();
    return MergeReport(
      added: added,
      updated: updated,
      linked: linked,
      removed: removed,
    );
  }

  /// The first day of the oldest month the phone has downloaded (issue #70):
  /// the history shows everything from there on, and the refresh of the older
  /// months reads from there. Null before the first download.
  Future<String?> historyKeptFrom() async {
    final db = await _holder.get();
    final row = await (db.select(
      db.settingsTable,
    )..where((t) => t.key.equals(historyKeptFromKey))).getSingleOrNull();
    final value = row?.value;
    return value != null && parseIsoDate(value) != null ? value : null;
  }

  /// The date of the oldest entry stored view-only as an older month
  /// ([EntryReadOnly.older]) that the server has (`synced`), or null.
  Future<String?> oldestOlderDate() async {
    final db = await _holder.get();
    final oldest = db.entriesTable.date.min();
    final row =
        await (db.selectOnly(db.entriesTable)
              ..addColumns([oldest])
              ..where(
                db.entriesTable.syncState.equals(SyncState.synced.dbName) &
                    db.entriesTable.serverId.isNotNull() &
                    db.entriesTable.readOnlyReason.equals(EntryReadOnly.older),
              ))
            .getSingle();
    return row.read(oldest);
  }

  /// The phone now holds the months from [date] on: moves [historyKeptFrom]
  /// back to [date] if it is earlier (never forward, issue #70: what was
  /// loaded once stays).
  Future<void> keepHistoryFrom(String date) async {
    if (parseIsoDate(date) == null) return;
    final old = await historyKeptFrom();
    if (old != null && old.compareTo(date) <= 0) return;
    final db = await _holder.get();
    await db
        .into(db.settingsTable)
        .insertOnConflictUpdate(
          SettingsTableCompanion(
            key: const Value(historyKeptFromKey),
            value: Value(date),
          ),
        );
    notifyListeners();
  }

  bool _sameAsRow(EntryRow r, ApiTransaction t) =>
      r.type == _typeForServer(r, t.income) &&
      r.accountId == t.accountId &&
      r.amountCents == t.amountCents &&
      r.currency == t.currency &&
      r.date == t.date &&
      r.categoryId == t.categoryId &&
      r.merchantId == t.merchantId &&
      r.tagIds == jsonEncode(t.tagIds) &&
      r.name == t.name;

  /// The phone made [row], sent it, and never saw the answer; the download
  /// shows that the server has it. Like [settleCreated], but the phone does not
  /// know what it sent: the server holding exactly what the row holds is
  /// `synced` (and a delete asked meanwhile stays a delete); anything else needs
  /// the user, who sees both versions on the resolve screen.
  Future<void> _linkToServer(
    AppDatabase db,
    EntryRow row,
    ApiTransaction t,
    DateTime now,
  ) async {
    final base = jsonEncode(t.toSnapshot());
    final version = ServerVersion.fromMap(t.toSnapshot())!;
    final linked = EntriesTableCompanion(
      serverId: Value(t.id),
      externalId: const Value(null),
      baseSnapshot: Value(base),
      attempt: Value(SendAttempt.none.dbName),
      attemptedAccountId: const Value(null),
      attemptCount: const Value(0),
      lastError: const Value(null),
      kind: Value(t.kind),
      excluded: Value(t.excluded),
      updatedAt: Value(now),
    );
    final EntriesTableCompanion write;
    if (row.syncState == SyncState.pendingDelete.dbName) {
      write = linked;
    } else if (_toEntry(row).matches(version)) {
      write = linked.copyWith(
        syncState: Value(_heldState(row).dbName),
        unsyncedSince: _splitWaits(row)
            ? Value(row.unsyncedSince ?? now)
            : const Value(null),
        readOnlyReason: Value(t.readOnlyReason),
      );
    } else {
      write = linked.copyWith(
        syncState: Value(SyncState.needsAttention.dbName),
        lastError: const Value(EntryError.differsFromServer),
      );
    }
    await (db.update(
      db.entriesTable,
    )..where((r) => r.localId.equals(row.localId))).write(write);
  }

  /// The `type` a row gets from what the server says about it. The server only
  /// knows the direction: a half of a transfer made on the phone keeps being a
  /// transfer half, whatever the server shows (M7).
  static String _typeForServer(EntryRow row, bool income) {
    final own = EntryType.fromDb(row.type);
    if (own.isTransfer && row.transferGroupId != null) {
      return (income ? EntryType.transferIn : EntryType.transferOut).dbName;
    }
    return income ? 'income' : 'expense';
  }

  Future<EntryRow?> _row(AppDatabase db, String localId) => (db.select(
    db.entriesTable,
  )..where((t) => t.localId.equals(localId))).getSingleOrNull();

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

  static List<String> _decodeTags(String text) {
    try {
      final json = jsonDecode(text);
      if (json is List) {
        return [
          for (final t in json)
            if (t is String) t,
        ];
      }
    } on FormatException {
      // Not a list: no tags.
    }
    return const [];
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
    merchantId: r.merchantId,
    newMerchantName: r.newMerchantName,
    tagIds: _decodeTags(r.tagIds),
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
    externalId: r.externalId,
    origin: r.origin,
    // Sure marks both halves `web_transfer` once it has matched them. For a
    // transfer made on the phone that changes nothing: the phone changes and
    // deletes both halves together (plan 6.5), it never edits one half alone.
    readOnlyReason:
        r.transferGroupId != null &&
            r.readOnlyReason == EntryReadOnly.webTransfer
        ? null
        : r.readOnlyReason,
    transferGroupId: r.transferGroupId,
    splitLines: SplitLines.decode(r.splitLines),
    splitSent: r.splitSent,
    kind: r.kind,
    excluded: r.excluded,
  );

  static String? _encodeSplits(List<SplitLine>? lines) =>
      lines == null ? null : SplitLines.encode(lines);

  /// Every category a draft uses (a split uses several), once each.
  static Set<String> _categoriesOf(EntryDraft draft) => {
    if (draft.splits != null)
      for (final l in draft.splits!) l.categoryId
    else
      draft.categoryId,
  };

  static bool _sameSplits(List<SplitLine>? a, List<SplitLine>? b) =>
      a == null || b == null ? a == b : SplitLines.sameParts(a, b);

  /// The phone made a split that the server does not have yet.
  static bool _splitWaits(EntryRow row) =>
      row.splitLines != null && !row.splitSent;

  /// What a row becomes when the server holds the phone's version of it: a
  /// split that is still to be sent keeps the row waiting (`pending_update`;
  /// the next send of it makes the split), anything else is `synced`.
  static SyncState _heldState(EntryRow row) =>
      _splitWaits(row) ? SyncState.pendingUpdate : SyncState.synced;
}

/// What [EntriesRepository.updateLocal] did.
enum EditOutcome {
  /// Written (or nothing had changed).
  saved,

  /// A split, a transfer from the web app, or an entry that is being deleted.
  notEditable,

  /// There is no such entry any more.
  notFound,
}

/// What [EntriesRepository.requestDelete] did.
enum DeleteOutcome {
  /// The entry never reached the server and is gone from the phone.
  removedLocally,

  /// The delete is waiting to go to the server.
  queued,

  /// Not allowed (read-only) or no such entry.
  notAllowed,
}

/// What the row became after the server answered a create or a change.
enum Settled {
  /// The row no longer exists.
  gone,

  /// The server holds what the phone holds.
  synced,

  /// The user changed the entry while the request was on its way; the change
  /// goes up next.
  changeFollows,

  /// The user deleted the entry while the request was on its way; the delete
  /// goes up next.
  deleting,

  /// The server holds something else than what was sent: the user decides.
  differs,
}

/// What a download changed on the phone.
class MergeReport {
  const MergeReport({
    this.added = 0,
    this.updated = 0,
    this.linked = 0,
    this.removed = 0,
  });

  final int added;
  final int updated;
  final int linked;
  final int removed;

  int get total => added + updated + linked + removed;
}
