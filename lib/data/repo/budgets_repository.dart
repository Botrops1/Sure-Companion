import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../api/api_budget.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';

/// What is left of the categories' budgets (issue #18), as the server last
/// said. Listeners are told after every change.
class BudgetsRepository extends ChangeNotifier {
  BudgetsRepository(this._holder);

  final DatabaseHolder _holder;

  /// The lines of the period starting on [periodStart].
  Future<List<BudgetLineRow>> loadFor(String periodStart) async {
    final db = await _holder.get();
    return (db.select(
      db.budgetsTable,
    )..where((t) => t.periodStart.equals(periodStart))).get();
  }

  /// Replaces the whole cache with [budget]'s lines (or empties it for null:
  /// the server has no budget for the period). Only the current period is kept.
  Future<void> replace(
    String periodStart,
    ApiBudget? budget,
    DateTime fetchedAt,
  ) async {
    final db = await _holder.get();
    await db.transaction(() async {
      await db.delete(db.budgetsTable).go();
      if (budget == null) return;
      for (final line in budget.lines) {
        await db
            .into(db.budgetsTable)
            .insertOnConflictUpdate(
              BudgetsTableCompanion.insert(
                periodStart: periodStart,
                categoryId: line.categoryId,
                parentId: Value(line.parentId),
                currency: budget.currency,
                availableCents: line.availableCents,
                fetchedAt: fetchedAt,
              ),
            );
      }
    });
    notifyListeners();
  }
}
