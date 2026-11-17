import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../api/api_account.dart';
import '../../domain/account.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';

/// Accounts in the local database: the server's data plus this phone's choice
/// of which to show and in what order. Listeners are told after every change.
class AccountsRepository extends ChangeNotifier {
  AccountsRepository(this._holder);

  final DatabaseHolder _holder;

  /// Selected accounts first (in the user's order), then the others by name.
  Future<List<Account>> loadAll() async {
    final db = await _holder.get();
    final rows = await db.select(db.accountsTable).get();
    final accounts = rows.map(_toAccount).toList();
    accounts.sort((a, b) {
      if (a.selected != b.selected) return a.selected ? -1 : 1;
      if (a.selected) return a.sortOrder.compareTo(b.sortOrder);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return accounts;
  }

  /// When the server last answered with the account list. `null` before the
  /// first download.
  Future<DateTime?> lastUpdated() async {
    final db = await _holder.get();
    final latest = db.accountsTable.fetchedAt.max();
    final row = await (db.selectOnly(
      db.accountsTable,
    )..addColumns([latest])).getSingle();
    return row.read(latest);
  }

  /// Applies a complete download, in one transaction:
  /// - new accounts are added (not selected),
  /// - known accounts get the server's data, keeping `selected` and `sortOrder`,
  /// - accounts the server no longer lists are marked gone, not deleted,
  /// - an account that is listed again is no longer gone.
  Future<void> replaceFromServer(
    List<ApiAccount> fromServer,
    DateTime fetchedAt,
  ) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final known = {
        for (final row in await db.select(db.accountsTable).get()) row.id: row,
      };
      final listed = <String>{};
      for (final a in fromServer) {
        listed.add(a.id);
        final serverFields = AccountsTableCompanion(
          name: Value(a.name),
          accountType: Value(a.accountType),
          subtype: Value(a.subtype),
          currency: Value(a.currency),
          classification: Value(a.classification),
          status: Value(a.status),
          balanceCents: Value(a.balanceCents),
          cashBalanceCents: Value(a.cashBalanceCents),
          fetchedAt: Value(fetchedAt),
          goneOnServerAt: const Value(null),
        );
        if (known.containsKey(a.id)) {
          await (db.update(
            db.accountsTable,
          )..where((t) => t.id.equals(a.id))).write(serverFields);
        } else {
          await db
              .into(db.accountsTable)
              .insert(serverFields.copyWith(id: Value(a.id)));
        }
      }
      for (final row in known.values) {
        if (!listed.contains(row.id) && row.goneOnServerAt == null) {
          await (db.update(db.accountsTable)..where((t) => t.id.equals(row.id)))
              .write(AccountsTableCompanion(goneOnServerAt: Value(fetchedAt)));
        }
      }
    });
    notifyListeners();
  }

  /// Removes every account, including the user's choice and order. Used when
  /// the phone is connected to a different family: these accounts belong to
  /// the old one.
  Future<void> deleteAll() async {
    final db = await _holder.get();
    await db.delete(db.accountsTable).go();
    notifyListeners();
  }

  /// Adds an account to the app or removes it. A newly added account goes to
  /// the end of the list and is shown on the home screen (issue #42).
  Future<void> setSelected(String id, bool selected) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final row = await (db.select(
        db.accountsTable,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (row == null || row.selected == selected) return;
      final ordered = await _selectedIds(db);
      if (selected) {
        ordered.add(id);
      } else {
        ordered.remove(id);
      }
      await (db.update(db.accountsTable)..where((t) => t.id.equals(id))).write(
        AccountsTableCompanion(
          selected: Value(selected),
          // Added again later: it starts out visible, like any new account.
          showOnHome: selected ? const Value(true) : const Value.absent(),
        ),
      );
      await _writeOrder(db, ordered);
    });
    notifyListeners();
  }

  /// Lists an added account on the home screen or not (issue #42). It stays
  /// added: the entry form and the other screens still offer it.
  Future<void> setShowOnHome(String id, bool show) async {
    final db = await _holder.get();
    final changed =
        await (db.update(db.accountsTable)
              ..where((t) => t.id.equals(id) & t.selected.equals(true)))
            .write(AccountsTableCompanion(showOnHome: Value(show)));
    if (changed > 0) notifyListeners();
  }

  /// Puts the selected accounts in the order of [orderedIds]. Ids that are not
  /// selected are ignored; selected accounts that are missing from the list
  /// follow at the end in their old order.
  Future<void> reorderSelected(List<String> orderedIds) async {
    final db = await _holder.get();
    await db.transaction(() async {
      final current = await _selectedIds(db);
      final wanted = <String>{
        for (final id in orderedIds)
          if (current.contains(id)) id,
      }.toList();
      final rest = current.where((id) => !wanted.contains(id));
      await _writeOrder(db, [...wanted, ...rest]);
    });
    notifyListeners();
  }

  /// Ids of the selected accounts in their saved order.
  Future<List<String>> _selectedIds(AppDatabase db) async {
    final rows =
        await (db.select(db.accountsTable)
              ..where((t) => t.selected.equals(true))
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    return [for (final r in rows) r.id];
  }

  Future<void> _writeOrder(AppDatabase db, List<String> ids) async {
    for (var i = 0; i < ids.length; i++) {
      await (db.update(db.accountsTable)..where((t) => t.id.equals(ids[i])))
          .write(AccountsTableCompanion(sortOrder: Value(i)));
    }
  }

  Account _toAccount(AccountRow r) => Account(
    id: r.id,
    name: r.name,
    accountType: r.accountType,
    subtype: r.subtype,
    currency: r.currency,
    balanceCents: r.balanceCents,
    fetchedAt: r.fetchedAt,
    selected: r.selected,
    showOnHome: r.showOnHome,
    sortOrder: r.sortOrder,
    goneOnServerAt: r.goneOnServerAt,
  );
}
