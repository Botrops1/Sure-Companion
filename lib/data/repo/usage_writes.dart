import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// Small writes for the "most used" order and the note suggestions (plan 5.4).
/// They take the open database so a caller can run them inside its own
/// transaction: saving an entry and counting it happen together.

/// One more use of [categoryId].
Future<void> bumpCategoryUsage(AppDatabase db, String categoryId) async {
  final row = await (db.select(
    db.categoryUsageTable,
  )..where((t) => t.categoryId.equals(categoryId))).getSingleOrNull();
  if (row == null) {
    await db
        .into(db.categoryUsageTable)
        .insert(
          CategoryUsageTableCompanion.insert(
            categoryId: categoryId,
            useCount90d: const Value(1),
          ),
        );
  } else {
    await (db.update(
      db.categoryUsageTable,
    )..where((t) => t.categoryId.equals(categoryId))).write(
      CategoryUsageTableCompanion(useCount90d: Value(row.useCount90d + 1)),
    );
  }
}

/// One more use of the note [text] (already checked with `isRememberableNote`).
Future<void> rememberNote(AppDatabase db, String text, DateTime now) async {
  final clean = text.trim();
  if (clean.isEmpty) return;
  final row = await (db.select(
    db.noteHistoryTable,
  )..where((t) => t.noteText.equals(clean))).getSingleOrNull();
  if (row == null) {
    await db
        .into(db.noteHistoryTable)
        .insert(
          NoteHistoryTableCompanion.insert(noteText: clean, lastUsedAt: now),
        );
  } else {
    await (db.update(
      db.noteHistoryTable,
    )..where((t) => t.noteText.equals(clean))).write(
      NoteHistoryTableCompanion(
        useCount: Value(row.useCount + 1),
        lastUsedAt: Value(now),
      ),
    );
  }
}
