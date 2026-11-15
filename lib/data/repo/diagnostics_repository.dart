import 'package:drift/drift.dart';

import '../../security/safe_logger.dart';
import '../db/app_database.dart';
import '../db/database_holder.dart';

/// Keeps the last [keep] sanitised log events in the encrypted database
/// (issue #22). Only the fields of [LogEntry] exist as columns, so nothing
/// else can be stored.
class DiagnosticsRepository {
  DiagnosticsRepository(this._holder, {this.keep = 200});

  final DatabaseHolder _holder;
  final int keep;

  /// Saves [entries] in one transaction and removes the oldest rows beyond
  /// [keep].
  Future<void> append(List<LogEntry> entries) async {
    if (entries.isEmpty) return;
    final db = await _holder.get();
    await db.transaction(() async {
      await db.batch((b) {
        b.insertAll(db.diagnosticsTable, [
          for (final e in entries)
            DiagnosticsTableCompanion.insert(
              time: e.time,
              event: e.event.name,
              method: Value(e.method?.name),
              pathTemplate: Value(e.pathTemplate),
              statusCode: Value(e.statusCode),
              count: Value(e.count),
              durationMs: Value(e.durationMs),
              errorType: Value(e.errorType),
            ),
        ]);
      });
      await db.customStatement(
        'DELETE FROM diagnostics WHERE id <= '
        '(SELECT MAX(id) FROM diagnostics) - ?',
        [keep],
      );
    });
  }

  /// The saved events, oldest first. A row whose event name this version does
  /// not know (written by a newer version) is skipped.
  Future<List<LogEntry>> load() async {
    final db = await _holder.get();
    final rows = await (db.select(
      db.diagnosticsTable,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    final events = {for (final e in LogEvent.values) e.name: e};
    final methods = {for (final m in LogHttpMethod.values) m.name: m};
    return [
      for (final r in rows)
        if (events[r.event] != null)
          LogEntry(
            time: r.time,
            event: events[r.event]!,
            method: methods[r.method],
            pathTemplate: r.pathTemplate,
            statusCode: r.statusCode,
            count: r.count,
            durationMs: r.durationMs,
            errorType: r.errorType,
          ),
    ];
  }

  Future<void> clear() async {
    final db = await _holder.get();
    await db.delete(db.diagnosticsTable).go();
  }
}
